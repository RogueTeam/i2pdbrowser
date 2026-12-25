#!/bin/sh
# Runs inside of the i2pd container. The data directory is in memory and empty,
# so put the settings and the address book there before i2pd starts.
cp -R /bundle/. "$DATA_DIR" && exec /entrypoint.sh "$@"
