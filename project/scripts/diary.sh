#!/bin/sh
# diary.sh phone|sim [SIMULATOR]   copies the play diary into private/diaries and prints the report
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
out="$root/private/diaries"
[ "$1" = sim ] && out="$out/simulator"
mkdir -p "$out"
if [ "$1" = sim ]; then
  cp -R "$(xcrun simctl get_app_container "${2:-iPhone 17}" dev.sonechko.game data)/Library/Application Support/Sonechko/Diary/." "$out/"
else
  info=$(mktemp)
  xcrun devicectl list devices --json-output "$info" >/dev/null 2>&1 || true
  udid=$(jq -r '[.result.devices[] | select(.hardwareProperties.platform == "iOS" and .connectionProperties.pairingState == "paired" and .connectionProperties.tunnelState != "unavailable")][0].hardwareProperties.udid // empty' "$info")
  rm -f "$info"
  [ -n "$udid" ] || { echo "No iPhone found. Connect it by cable and unlock it."; exit 1; }
  xcrun devicectl device copy from --device "$udid" --domain-type appDataContainer --domain-identifier dev.sonechko.game \
    --source "Library/Application Support/Sonechko/Diary" --destination "$out" >/dev/null
fi
"$root/project/packages/SonechkoWorld/.build/release/studio" diary "$out"
