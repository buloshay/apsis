#!/usr/bin/env bash
set -euo pipefail

# Usage: capture_sim.sh <device_udid> <app_path> <bundle_id> <theme:light|dark> <screen> <out_png>
UDID="$1"
APP_PATH="$2"
BUNDLE_ID="$3"
THEME="$4"
SCREEN="$5"
OUT_PNG="$6"

mkdir -p "$(dirname "$OUT_PNG")"

STATE=$(xcrun simctl list devices | grep "$UDID" || true)
if [[ "$STATE" != *"(Booted)"* ]]; then
  xcrun simctl boot "$UDID" 2>/dev/null || true
  xcrun simctl bootstatus "$UDID" -b
fi

xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --batteryState charged \
  --batteryLevel 100 2>/dev/null || true
xcrun simctl ui "$UDID" appearance "$THEME"
if [[ "${SKIP_INSTALL:-0}" != "1" ]]; then
  xcrun simctl install "$UDID" "$APP_PATH"
fi
xcrun simctl launch "$UDID" "$BUNDLE_ID" \
  -AppleLanguages "(en)" \
  -AppleLocale "en_US" \
  -ui-theme "$THEME" \
  -ui-screen "$SCREEN" \
  -ui-onboarding-complete YES >/dev/null

sleep 4.5
xcrun simctl io "$UDID" screenshot "$OUT_PNG" >/dev/null
xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
echo "Captured: $OUT_PNG"
