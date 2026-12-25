# Runs the browser together with its own i2pd. Used by the start scripts for Linux, macOS
# and Flatpak, which set $root and start_firefox before.

tmp="${TMPDIR:-/tmp}"

# These would lead Firefox to the home directory of the user
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME

# Files that the user saves go next to the browser, if that is possible
[ -w "$root" ] && export I2PDBROWSER_DOWNLOADS="$root/Downloads"

# A random port that nobody uses. The range is below the ports that Linux and macOS
# give to outgoing connections.
random_port () {
    local port
    while :; do
        port=$((20000 + (RANDOM * 32768 + RANDOM) % 12000))
        (exec 3<> "/dev/tcp/127.0.0.1/$port") 2>/dev/null || break
    done
    echo "$port"
}

# Delete what is left of sessions that did not end normally, like after a crash
remove_old_sessions () {
    local old
    for old in "$tmp"/i2pdbrowser.*; do
        if [ -O "$old" ] && ! kill -0 "$(cat "$old/pid")"; then
            rm -rf -- "$old"
        fi
    done
} 2>/dev/null

# One session: a fresh i2pd and a fresh profile. All they write goes into one
# temporary directory that is deleted at the end. Succeeds if the user asked for a
# new identity.
run_session () (
    browser=
    state="$(mktemp -d "$tmp/i2pdbrowser.XXXXXXXX")" || exit 1
    sh -c 'echo "$PPID"' > "$state/pid"

    end_session () {
        trap '' HUP INT TERM
        [ -z "$browser" ] || kill "$browser" 2>/dev/null
        wait # until i2pd has finished starting
        "$root/i2pd/i2pd" stop "$state"
        rm -rf -- "$state"
    }
    trap end_session EXIT
    # More signals are ignored then, they would stop the clean-up half way
    trap 'trap "" HUP INT TERM; exit 1' HUP INT TERM

    I2PDBROWSER_PROXY_PORT="$(random_port)"
    I2PDBROWSER_CONSOLE_PORT="$(random_port)"
    export I2PDBROWSER_PROXY_PORT I2PDBROWSER_CONSOLE_PORT
    "$root/i2pd/i2pd" start "$state" "$I2PDBROWSER_PROXY_PORT" "$I2PDBROWSER_CONSOLE_PORT" &

    mkdir "$state/home" "$state/tmp"
    cp -R data "$state/profile"
    # The last two are for macOS, where Firefox does not look at HOME
    HOME="$state/home" TMPDIR="$state/tmp" \
        MOZ_APP_DATA="$state/home" MOZ_LOCAL_APP_DATA="$state/home" \
        start_firefox -no-remote -profile "$state/profile" "$@" &
    browser=$!
    wait "$browser"
    browser=

    [ -e "$state/profile/new-identity" ]
)

run_browser () {
    remove_old_sessions
    while run_session "$@"; do
        set -- # the addresses were only for the first session
    done
}
