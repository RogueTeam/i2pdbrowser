#!/bin/sh
# Runs inside of the i2pd container. The data directory is in memory and empty,
# so put the settings and the address book there before i2pd starts.
#
#   container.sh [keep] OPTION...  start i2pd
#   container.sh stop              end it, but not the container if it was started with "keep"

if [ "$1" = stop ]; then
	touch "$DATA_DIR/stopped"
	kill $(pidof i2pd)
	while pidof i2pd; do sleep 0.2; done
	exit
fi

cp -R /bundle/. "$DATA_DIR" || exit
[ "$1" = keep ] || exec /entrypoint.sh "$@"
shift
/entrypoint.sh "$@" &
wait
# The data is gone with the container. Give the start script time to copy it.
[ ! -e "$DATA_DIR/stopped" ] || sleep 60
