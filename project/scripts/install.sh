#!/bin/sh
# Builds the game and installs it on the connected iPhone.
set -e
cd "$(dirname "$0")/../app"
build="$HOME/Library/Developer/Xcode/DerivedData/Sonechko-just"
[ -f Local.xcconfig ] || { echo "Create project/app/Local.xcconfig with your team: DEVELOPMENT_TEAM = XXXXXXXXXX"; exit 1; }
info=$(mktemp)
xcrun devicectl list devices --json-output "$info" >/dev/null 2>&1 || true
udid=$(jq -r '[.result.devices[] | select(.hardwareProperties.platform == "iOS" and .connectionProperties.pairingState == "paired" and .connectionProperties.tunnelState != "unavailable")][0].hardwareProperties.udid // empty' "$info")
rm -f "$info"
[ -n "$udid" ] || { echo "No iPhone found. Connect it by cable and unlock it."; exit 1; }
xcodebuild -project Sonechko.xcodeproj -scheme Sonechko -configuration Release -destination "id=$udid" -derivedDataPath "$build" \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration -quiet build
xcrun devicectl device install app --device "$udid" "$build"/Build/Products/Release-iphoneos/Sonechko.app
xcrun devicectl device process launch --device "$udid" dev.sonechko.game
