#!/usr/bin/env bash
# Builds "Time Clock.app" into ./build. Pass --install to also copy it to /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)/TimeClock"

APP="build/Time Clock.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/TimeClock"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"   # ad-hoc signature so macOS will run it locally

echo "Built: $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x TimeClock 2>/dev/null || true
  rm -rf "/Applications/Time Clock.app"
  cp -R "$APP" /Applications/
  echo "Installed: /Applications/Time Clock.app"
  open "/Applications/Time Clock.app"
fi
