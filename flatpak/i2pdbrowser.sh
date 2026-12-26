#!/bin/bash

# Copyright (c) 2026, The PurpleI2P Project
# This file is part of Purple i2pd project and licensed under BSD3
# See full license text in LICENSE file at top of project tree

# Starts the browser inside of its Flatpak.

root=/app/i2pdbrowser
cd "$root/browser" || exit 1

# All running copies of a Flatpak see the same /tmp, so each gets its own directory there
TMPDIR="$(mktemp -d)"
export TMPDIR
trap 'rm -rf "$TMPDIR"' EXIT

# The app has no access to files of the user. This is only the folder in which the file
# dialog of the desktop starts.
I2PDBROWSER_DOWNLOADS="$(xdg-user-dir DOWNLOAD || echo "$HOME/Downloads")"
export I2PDBROWSER_DOWNLOADS

# The browser itself cannot be changed here, but every Flatpak has a folder of its own
export I2PDBROWSER_STORED_ROUTER="$XDG_DATA_HOME/router"

# The desktop finds the icon of the window by this name
export MOZ_APP_REMOTINGNAME="$FLATPAK_ID"

export GSETTINGS_BACKEND=memory

start_firefox () {
    # Only the fonts of the browser, not the ones of this computer
    export FONTCONFIG_FILE="$PWD/fonts/fonts.conf"
    exec ./firefox "$@"
}

. ./session.sh

run_browser "$@"
