# Copyright (c) 2026, The PurpleI2P Project
# This file is part of Purple i2pd project and licensed under BSD3
# See full license text in LICENSE file at top of project tree

# Runs the browser together with its own i2pd. Started by StartI2PdBrowser.bat.
#
# All that both of them write goes to the folder "session", which is deleted when the
# browser is closed. Only a router that the user wants to keep is stored, in "Router".
# If Podman is available, i2pd runs in its official container. Otherwise it runs as a
# normal process. Set I2PD_NO_PODMAN=1 to never use Podman.

Set-Location $PSScriptRoot
$session = Join-Path $PSScriptRoot 'session'
$firefox = Join-Path $PSScriptRoot 'Firefox\App\Firefox\firefox.exe'
$i2pd = Join-Path $PSScriptRoot 'i2pd\i2pd.exe'
$stored = Join-Path $PSScriptRoot 'Router'
$container = 'i2pdbrowser'

# Keep the router hidden: it is not listed in the network database, publishes no
# address, opens no port on the home router and carries no traffic for others.
$hidden = '--notransit', '--upnp.enabled=false',
    '--trust.enabled=true', '--trust.hidden=true',
    '--ntcp2.published=false', '--ssu2.published=false',
    '--ssu2.firewalled4=true', '--ssu2.firewalled6=true'

# What belongs to a stored router: its keys, the other routers it knows and how well they
# work. The address book and all other files stay out, because they tell which sites were
# visited.
$routerFiles = 'router.keys', 'router.info', 'ntcp2.keys', 'ssu2.keys', 'netDb', 'peerProfiles'

# Is this file or registry value from this copy of the browser?
filter Select-Own {
    if ("$_".StartsWith("$PSScriptRoot\", 'OrdinalIgnoreCase')) { $_ }
}

function Get-OwnProcess($name) {
    Get-Process $name -ErrorAction SilentlyContinue | Where-Object { $_.Path | Select-Own }
}

# Two free ports. Both stay open until both are known, so that they are different.
function Get-RandomPort {
    $listeners = 1, 2 | ForEach-Object {
        $listener = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback), 0
        $listener.Start()
        $listener
    }
    $listeners | ForEach-Object { $_.LocalEndpoint.Port; $_.Stop() }
}

function Test-Podman {
    if ($env:I2PD_NO_PODMAN -or -not (Get-Command podman -ErrorAction SilentlyContinue)) {
        return $false
    }
    podman info 2>&1 | Out-Null
    $LASTEXITCODE -eq 0
}

function Copy-Router($from, $to) {
    New-Item $to -ItemType Directory -Force | Out-Null
    foreach ($file in $routerFiles) {
        if (Test-Path "$from\$file") {
            Copy-Item "$from\$file" $to -Recurse -Force -ErrorAction Stop
        }
    }
}

# Put it back. The old files stay until all new ones are there.
function Save-Router {
    Remove-Folder "$stored\new"
    try {
        Copy-Router 'session\i2pd' "$stored\new"
    } catch { return }
    foreach ($file in Get-ChildItem "$stored\new") {
        Remove-Folder "$stored\$($file.Name)"
        Move-Item $file.FullName $stored
    }
    Remove-Folder "$stored\new"
}

# The container has no access to files of this computer. Its data is kept in memory
# and is gone when it stops.
function Start-Podman($keep) {
    $version = (Get-Content 'i2pd\I2PD_VERSION' -TotalCount 1).Trim()
    $mode = @(if ($keep) { 'keep' })
    podman create --rm --replace --name $container `
        --read-only --cap-drop=all --security-opt=no-new-privileges `
        --tmpfs '/home/i2pd/data:rw,mode=1777' `
        -p "127.0.0.1:${proxyPort}:4444" -p "127.0.0.1:${consolePort}:7070" `
        --entrypoint /bin/sh "docker.io/purplei2p/i2pd:release-$version" `
        /bundle/container.sh @mode `
        --httpproxy.address=0.0.0.0 --http.address=0.0.0.0 --http.hostname=127.0.0.1 `
        @hidden | Out-Null
    if ($LASTEXITCODE) { return $false }
    # A relative path, because Podman takes a drive letter for the name of a container
    podman cp 'session/i2pd' "${container}:/bundle" | Out-Null
    if ($LASTEXITCODE) { return $false }
    podman start $container | Out-Null

    # Podman runs in a virtual machine. Make sure that the container lives, it is removed
    # as soon as it stops, and that its ports really arrive here.
    foreach ($try in 1..10) {
        Start-Sleep 1
        podman container exists $container
        if ($LASTEXITCODE) { return $false }
        try {
            (New-Object Net.Sockets.TcpClient '127.0.0.1', $consolePort).Close()
            return $true
        } catch { }
    }
    $false
}

function Stop-Podman($keep) {
    if ($keep) {
        # The data would be gone with the container, so end only i2pd before
        podman exec $container /bin/sh /bundle/container.sh stop 2>&1 | Out-Null
        podman cp "${container}:/home/i2pd/data/." 'session/i2pd' 2>&1 | Out-Null
        podman kill $container 2>&1 | Out-Null
    } else {
        podman stop -t 5 $container 2>&1 | Out-Null
    }
}

# Returns what is wrong, or nothing if i2pd runs
function Start-I2pd {
    if (-not (Test-Path $i2pd)) {
        # Podman was there when the browser was built, but not any more
        build\build.cmd --i2pd-only --skipwait | Out-Host
    }
    # On Windows i2pd does not start while another one is running
    $desktop = (Get-Process -Id $PID).SessionId
    if (Get-Process i2pd -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $desktop }) {
        return 'Another i2pd is running on this computer. The browser only uses its own, and ' +
            'Windows cannot run both. Please close the other one.'
    }
    Copy-Item 'i2pd\certificates' 'session\i2pd' -Recurse -Force
    # Without -NoNewWindow Windows asks if it should run a file from the internet
    $process = Start-Process $i2pd -NoNewWindow -PassThru -ErrorAction Stop -ArgumentList (@(
            '--datadir=session\i2pd', "--httpproxy.port=$proxyPort", "--http.port=$consolePort"
        ) + $hidden)
    if ($process.WaitForExit(1000)) { return 'i2pd ended right after the start.' }
}

function Stop-I2pd {
    foreach ($process in Get-OwnProcess i2pd) {
        taskkill /pid $process.Id | Out-Null # lets it remove its icon from the taskbar
        if (-not $process.WaitForExit(5000)) { Stop-Process $process -Force }
    }
}

# Starts i2pd with the router that the user has chosen. Firefox asks for it and leaves the
# answer in the file "router". Without this file it asks again and shows "problem". Returns
# how i2pd runs, or nothing.
function Start-Router($keep) {
    Remove-Folder 'session\i2pd' # from an attempt that failed
    New-Item 'session\i2pd' -ItemType Directory | Out-Null
    foreach ($item in 'i2pd.conf', 'tunnels.conf', 'tunnels.d', 'addressbook', 'container.sh') {
        Copy-Item "i2pd\$item" 'session\i2pd' -Recurse
    }
    try {
        if ($keep) { Copy-Router $stored 'session\i2pd' }
        if (Test-Podman) {
            if (Start-Podman $keep) { return 'podman' }
            Write-Host 'Podman could not start i2pd, running it as a normal process'
            podman rm -f $container 2>&1 | Out-Null
        }
        $problem = Start-I2pd
        if (-not $problem) { return 'process' }
    } catch {
        $problem = "i2pd could not be started. $_"
    }
    [IO.File]::WriteAllText("$session\problem", $problem)
    Remove-Item 'session\router'
}

# Firefox writes these outside of its folder, whatever it is told: a directory for
# updates and a few values in the registry. Those of other installations stay.
function Remove-Trace {
    $updates = Get-Content 'session\profile\update-directory' -ErrorAction SilentlyContinue
    if ($updates -match '^(.+\\Mozilla-[^\\]+)\\updates\\(\w+)$') {
        $root = $Matches[1]
        $hash = $Matches[2]
        Remove-Item $updates, "$root\UpdateLock-$hash",
            "HKCU:\Software\Mozilla\Firefox\Installer\$hash" `
            -Recurse -Force -ErrorAction SilentlyContinue
        "$root\updates", $root | Where-Object { -not (Get-ChildItem $_ -Force) } | Remove-Item
    }
    $keys = @(Get-ChildItem HKCU:\Software\Mozilla\Firefox -ErrorAction SilentlyContinue)
    foreach ($key in $keys) {
        $key.GetValueNames() | Select-Own |
            ForEach-Object { Remove-ItemProperty -LiteralPath $key.PSPath -Name $_ }
    }
    @($keys | ForEach-Object { $_.PSPath }) +
        'HKCU:\Software\Mozilla\Firefox' + 'HKCU:\Software\Mozilla' |
        Get-Item -ErrorAction SilentlyContinue |
        Where-Object { $_.ValueCount + $_.SubKeyCount -eq 0 } | Remove-Item
}

# Files can stay locked for a moment after a process has ended
function Remove-Folder($path) {
    foreach ($try in 1..20) {
        if (-not (Test-Path $path)) { return }
        Remove-Item $path -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $path) { Start-Sleep -Milliseconds 250 }
    }
}

function Remove-Session {
    Stop-I2pd
    Remove-Trace
    Remove-Folder $session
}

if (Get-OwnProcess firefox) {
    exit # the browser is already running
}

$Host.UI.RawUI.WindowTitle = 'I2Pd Browser'
Write-Host @'
I2Pd Browser is running.

This window waits until the browser is closed. Then it stops i2pd, deletes all data of
this session and closes by itself.
'@

$addresses = $args
$env:TEMP = $env:TMP = Join-Path $session 'tmp'
$env:MOZ_APP_DATA = $env:MOZ_LOCAL_APP_DATA = Join-Path $session 'app'
$env:I2PDBROWSER_DOWNLOADS = Join-Path $PSScriptRoot 'Downloads'
$env:I2PDBROWSER_STORED_ROUTER = $stored
$newIdentity = $false

do {
    Remove-Session
    New-Item session\tmp, session\app -ItemType Directory | Out-Null
    # The user decides which router to use, but a new identity is never the stored one
    if ($newIdentity) { Set-Content 'session\router' 'fresh' }
    $running = $keep = $null
    $proxyPort, $consolePort = Get-RandomPort
    $env:I2PDBROWSER_PROXY_PORT = $proxyPort
    $env:I2PDBROWSER_CONSOLE_PORT = $consolePort

    # The security level is only for this session. To change it, Firefox leaves a new one
    # and ends.
    $env:I2PDBROWSER_SECURITY_LEVEL = 'safest'
    while ($env:I2PDBROWSER_SECURITY_LEVEL) {
        Remove-Folder 'session\profile'
        Copy-Item Firefox\App\DefaultData\profile session -Recurse
        $browser = Start-Process $firefox -NoNewWindow -PassThru -ArgumentList (@(
                '-no-remote', '-profile', 'session\profile') + $addresses)
        $addresses = @() # only for the first start

        # The process that was started may end as soon as it has started the real one, and a
        # new process is not in the list immediately
        while (($browser -and -not $browser.HasExited) -or (Get-OwnProcess firefox)) {
            if (-not $running -and (Test-Path 'session\router')) {
                $keep = (Get-Content 'session\router') -eq 'stored'
                $running = Start-Router $keep
            }
            Start-Sleep -Milliseconds 300
        }
        $env:I2PDBROWSER_SECURITY_LEVEL =
            Get-Content 'session\security-level' -ErrorAction SilentlyContinue
        Remove-Item 'session\security-level' -ErrorAction SilentlyContinue
    }

    if ($running -eq 'podman') { Stop-Podman $keep }
    Stop-I2pd
    if ($running -and $keep) { Save-Router }
    # The "New Identity" button leaves this file
    $newIdentity = Test-Path 'session\new-identity'
} while ($newIdentity)

Remove-Session
