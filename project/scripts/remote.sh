#!/bin/sh
# remote.sh SIMULATOR COMMAND...   sends commands to the running app (see project/app/Sonechko/Debug/Remote.swift)
set -e
sim=$1; shift
dir="$(xcrun simctl get_app_container "$sim" dev.sonechko.game data)/Documents/remote"
rm -f "$dir/out.json"
printf '%s\n' "$@" > "$dir/in.tmp"
mv "$dir/in.tmp" "$dir/in.txt"
i=0
while [ ! -f "$dir/out.json" ]; do
  i=$((i + 1)); [ $i -lt 1200 ] || { echo "The app didn't answer. Is it running?"; exit 1; }
  sleep 0.1
done
sleep 0.1
cat "$dir/out.json"
