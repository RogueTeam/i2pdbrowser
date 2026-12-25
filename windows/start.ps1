# Copyright (c) 2026, The PurpleI2P Project
# This file is part of Purple i2pd project and licensed under BSD3
# See full license text in LICENSE file at top of project tree

# Runs the browser together with its own i2pd. Started by StartI2PdBrowser.bat.
#
# All that both of them write goes to the folder "session", which is deleted when the
# browser is closed. If Podman is available, i2pd runs in its official container.
# Otherwise it runs as a normal process. Set I2PD_NO_PODMAN=1 to never use Podman.

Set-Location $PSScriptRoot
$session = Join-Path $PSScriptRoot 'session'
$firefox = Join-Path $PSScriptRoot 'Firefox\App\Firefox\firefox.exe'
$i2pd = Join-Path $PSScriptRoot 'i2pd\i2pd.exe'
$container = 'i2pdbrowser'

# Keep the router hidden: it is not listed in the network database, publishes no
# address, opens no port on the home router and carries no traffic for others.
$hidden = '--notransit', '--upnp.enabled=false',
    '--trust.enabled=true', '--trust.hidden=true',
    '--ntcp2.published=false', '--ssu2.published=false',
    '--ssu2.firewalled4=true', '--ssu2.firewalled6=true'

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

# The container has no access to files of this computer. Its data is kept in memory
# and is gone when it stops.
function Start-Podman($proxyPort, $consolePort) {
    $version = (Get-Content 'i2pd\I2PD_VERSION' -TotalCount 1).Trim()
    podman create --rm --replace --name $container `
        --read-only --cap-drop=all --security-opt=no-new-privileges `
        --tmpfs '/home/i2pd/data:rw,mode=1777' `
        -p "127.0.0.1:${proxyPort}:4444" -p "127.0.0.1:${consolePort}:7070" `
        --entrypoint /bin/sh "docker.io/purplei2p/i2pd:release-$version" /bundle/container.sh `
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

function Show-Message($text, $type) {
    (New-Object -ComObject WScript.Shell).Popup($text, 0, 'I2Pd Browser', $type)
}

# Returns the process, or nothing if i2pd does not run
function Start-I2pd($proxyPort, $consolePort) {
    if (-not (Test-Path $i2pd)) {
        # Podman was there when the browser was built, but not any more
        build\build.cmd --i2pd-only --skipwait | Out-Host
    }
    # On Windows i2pd does not start while another one is running
    $desktop = (Get-Process -Id $PID).SessionId
    while (Get-Process i2pd -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $desktop }) {
        $answer = Show-Message ('Another i2pd is running on this computer. The browser only ' +
            'uses its own, and Windows cannot run both. Please close the other one.') 0x35
        if ($answer -ne 4) { return } # anything but "Retry"
    }
    Copy-Item 'i2pd\certificates' 'session\i2pd' -Recurse
    # Without -NoNewWindow Windows asks if it should run a file from the internet
    $process = Start-Process $i2pd -NoNewWindow -PassThru -ArgumentList (@(
            '--datadir=session\i2pd', "--httpproxy.port=$proxyPort", "--http.port=$consolePort"
        ) + $hidden)
    if (-not $process) {
        Show-Message "i2pd could not be started. $($Error[0])" 0x10 | Out-Null
    }
    $process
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

function Remove-Session {
    foreach ($process in Get-OwnProcess i2pd) {
        taskkill /pid $process.Id | Out-Null # lets it remove its icon from the taskbar
        if (-not $process.WaitForExit(5000)) { Stop-Process $process -Force }
    }
    Remove-Trace
    # Files can stay locked for a moment after a process has ended
    foreach ($try in 1..20) {
        if (-not (Test-Path $session)) { return }
        Remove-Item $session -Recurse -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 250
    }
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

do {
    Remove-Session
    New-Item session\i2pd, session\tmp, session\app -ItemType Directory | Out-Null
    Copy-Item Firefox\App\DefaultData\profile session -Recurse
    foreach ($item in 'i2pd.conf', 'tunnels.conf', 'tunnels.d', 'addressbook', 'container.sh') {
        Copy-Item "i2pd\$item" session\i2pd -Recurse
    }

    $proxyPort, $consolePort = Get-RandomPort
    $env:I2PDBROWSER_PROXY_PORT = $proxyPort
    $env:I2PDBROWSER_CONSOLE_PORT = $consolePort
    Start-Process $firefox -NoNewWindow -ArgumentList (@(
            '-no-remote', '-profile', 'session\profile') + $addresses)
    $addresses = @() # only for the first session

    $podman = Test-Podman
    if ($podman -and -not (Start-Podman $proxyPort $consolePort)) {
        Write-Host 'Podman could not start i2pd, running it as a normal process'
        podman rm -f $container 2>&1 | Out-Null
        $podman = $false
    }
    if (-not $podman -and -not (Start-I2pd $proxyPort $consolePort)) {
        Get-OwnProcess firefox | Stop-Process -Force
    }

    while (Get-OwnProcess firefox) { Start-Sleep -Milliseconds 500 }
    if ($podman) {
        podman stop -t 5 $container 2>&1 | Out-Null
    }
    # The "New Identity" button leaves this file
    $newIdentity = Test-Path 'session\profile\new-identity'
} while ($newIdentity)

Remove-Session
