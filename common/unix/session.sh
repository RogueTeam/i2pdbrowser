# Runs the browser together with its own i2pd. Used by the start scripts for Linux, macOS
# and Flatpak, which set $root and start_firefox before.
#
# All that stays goes next to the browser: files that the user saves, and the router if the
# user wants to keep it. If the browser is a single file, its start script says in
# $I2PBROWSER_FOLDER where that is.

# On a Mac this ends with a slash. Firefox there takes a path as it is, and refuses every file
# below one with two slashes in a row.
tmp="${TMPDIR:-/tmp}"
tmp="${tmp%/}"

# These would lead Firefox to the home directory of the user
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME

folder="${I2PBROWSER_FOLDER:-$root}"
if [ -w "$folder" ] || { [ ! -e "$folder" ] && [ -w "$(dirname "$folder")" ]; }; then
    export I2PBROWSER_DOWNLOADS="$folder/Downloads"
    export I2PBROWSER_STORED_ROUTER="$folder/Router"
else
    # HOME changes for Firefox, so tell it where the real one is
    export I2PBROWSER_DOWNLOADS="${I2PBROWSER_DOWNLOADS:-$HOME/Downloads}"
fi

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
    for old in "$tmp"/i2pbrowser.*; do
        if [ -O "$old" ] && ! kill -0 "$(cat "$old/pid")"; then
            "$root/i2pd/i2pd" clean "$old"
            rm -rf -- "$old"
        fi
    done
} 2>/dev/null

# Starts i2pd when the user has chosen a router. Firefox asks for it and leaves the answer
# in the file "router". Without this file it asks again and shows "problem".
start_router () {
    local store
    until [ -e "$state/end" ]; do
        if [ -e "$state/router" ]; then
            store=
            [ "$(cat "$state/router")" != stored ] || store="$I2PBROWSER_STORED_ROUTER"
            "$root/i2pd/i2pd" start "$state" "$I2PBROWSER_PROXY_PORT" \
                "$I2PBROWSER_CONSOLE_PORT" "$store" > "$state/message" && return
            mv "$state/message" "$state/problem"
            rm "$state/router"
        fi
        sleep 0.2
    done
}

# One session: i2pd and Firefox with an empty profile. All they write goes into one
# temporary directory that is deleted at the end. Succeeds if the user asked for a new
# identity.
run_session () (
    browser=
    state="$(mktemp -d "$tmp/i2pbrowser.XXXXXXXX")" || exit 1
    sh -c 'echo "$PPID"' > "$state/pid"

    end_session () {
        trap '' HUP INT TERM
        [ -z "$browser" ] || kill "$browser" 2>/dev/null
        touch "$state/end"
        wait # until i2pd has finished starting
        "$root/i2pd/i2pd" stop "$state"
        rm -rf -- "$state"
    }
    trap end_session EXIT
    # More signals are ignored then, they would stop the clean-up half way
    trap 'trap "" HUP INT TERM; exit 1' HUP INT TERM

    I2PBROWSER_PROXY_PORT="$(random_port)"
    I2PBROWSER_CONSOLE_PORT="$(random_port)"
    export I2PBROWSER_PROXY_PORT I2PBROWSER_CONSOLE_PORT
    [ -z "$router" ] || echo "$router" > "$state/router"
    start_router &

    # The security level is only for this session. To change it, Firefox leaves a new one
    # and ends.
    mkdir "$state/home" "$state/tmp"
    export I2PBROWSER_SECURITY_LEVEL=safest
    while [ -n "$I2PBROWSER_SECURITY_LEVEL" ]; do
        rm -rf "$state/profile"
        mkdir "$state/profile"
        # The last two are for macOS, where Firefox does not look at HOME
        HOME="$state/home" TMPDIR="$state/tmp" \
            MOZ_APP_DATA="$state/home" MOZ_LOCAL_APP_DATA="$state/home" \
            start_firefox -no-remote -profile "$state/profile" "$@" &
        browser=$!
        wait "$browser"
        browser=
        set -- # the addresses were only for the first start
        I2PBROWSER_SECURITY_LEVEL="$(cat "$state/security-level" 2>/dev/null)"
        rm -f "$state/security-level"
    done

    [ -e "$state/new-identity" ]
)

run_browser () {
    remove_old_sessions
    router= # the user decides
    while run_session "$@"; do
        router=fresh # a new identity, so never the stored one
        set --
    done
}
