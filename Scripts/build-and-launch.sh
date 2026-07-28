#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/Pantrio.xcodeproj"
SCHEME="${SCHEME:-Pantrio}"
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17 Pro}"
BUNDLE_ID="${BUNDLE_ID:-com.example.Pantrio}"
DERIVED_DATA="${DERIVED_DATA:-$ROOT/DerivedData}"
SCREENSHOT_PATH="${SCREENSHOT_PATH:-$ROOT/ValidationResults/pantrio-launch.png}"

for command in xcodebuild xcrun python3; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "$command is required. Run this script on a Mac with Xcode installed." >&2
    exit 1
  fi
done

SIMULATOR_ID="$({ xcrun simctl list devices available --json || true; } | python3 -c '
import json
import sys

name = sys.argv[1]
try:
    devices = [
        device
        for runtime_devices in json.load(sys.stdin)["devices"].values()
        for device in runtime_devices
        if device["name"] == name and device.get("isAvailable", True)
    ]
except (KeyError, json.JSONDecodeError):
    devices = []

if devices:
    booted = next((device for device in devices if device["state"] == "Booted"), devices[0])
    print(booted["udid"])
' "$SIMULATOR_NAME")"

if [[ -z "$SIMULATOR_ID" ]]; then
  echo "No available simulator named '$SIMULATOR_NAME'." >&2
  echo "Choose one with: SIMULATOR_NAME='<device name>' $0" >&2
  xcrun simctl list devices available >&2
  exit 1
fi

open -a Simulator
xcrun simctl boot "$SIMULATOR_ID" 2>/dev/null || true
xcrun simctl bootstatus "$SIMULATOR_ID" -b

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  build

APP_PATH="$DERIVED_DATA/Build/Products/Debug-iphonesimulator/Pantrio.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Built app was not found at $APP_PATH." >&2
  exit 1
fi

xcrun simctl install "$SIMULATOR_ID" "$APP_PATH"
xcrun simctl launch --terminate-running-process "$SIMULATOR_ID" "$BUNDLE_ID" "$@"

mkdir -p "$(dirname "$SCREENSHOT_PATH")"
sleep 2
xcrun simctl io "$SIMULATOR_ID" screenshot "$SCREENSHOT_PATH"

echo "Launched $BUNDLE_ID with scheme $SCHEME on $SIMULATOR_NAME ($SIMULATOR_ID)."
echo "Screenshot: $SCREENSHOT_PATH"
