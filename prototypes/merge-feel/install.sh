#!/bin/sh
# Builds the prototype and installs it on the connected iPhone.
set -e
cd "$(dirname "$0")"
info=$(mktemp)
xcrun devicectl list devices --json-output "$info" >/dev/null 2>&1 || true
udid=$(jq -r '[.result.devices[] | select(.hardwareProperties.platform == "iOS" and .connectionProperties.pairingState == "paired" and .connectionProperties.tunnelState != "unavailable")][0].hardwareProperties.udid // empty' "$info")
rm -f "$info"
[ -n "$udid" ] || { echo "No iPhone found. Connect it by cable and unlock it."; exit 1; }
xcodebuild -project MergeFeel.xcodeproj -scheme MergeFeel -destination "id=$udid" -derivedDataPath build \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration -quiet build
xcrun devicectl device install app --device "$udid" build/Build/Products/Debug-iphoneos/MergeFeel.app
xcrun devicectl device process launch --device "$udid" dev.mergefeel.prototype
