#!/bin/bash
# ./build.sh           build dist/Windows Like Windows.app
# ./build.sh install   also copy it to /Applications and relaunch it
set -euo pipefail
cd "$(dirname "$0")"
NAME="Windows Like Windows"
IDENTITY="Windows Like Windows Local Signing"
APP="$PWD/dist/$NAME.app"

swift build -c release
mkdir -p "$APP/Contents/MacOS"
cp .build/release/WindowsLikeWindows "$APP/Contents/MacOS/WindowsLikeWindows"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.alexwait.WindowsLikeWindows</string>
<key>CFBundleName</key><string>Windows Like Windows</string>
<key>CFBundleExecutable</key><string>WindowsLikeWindows</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

if security find-identity -p codesigning | grep -q "$IDENTITY"; then
  codesign --force --sign "$IDENTITY" "$APP"
else
  echo "No '$IDENTITY' identity; signing ad hoc. Accessibility access will reset on each rebuild."
  echo "Run scripts/make-signing-cert.sh once to fix that."
  codesign --force --sign - "$APP"
fi
echo "Built: $APP"

if [[ "${1:-}" == "install" ]]; then
  pkill -x WindowsLikeWindows || true
  ditto "$APP" "/Applications/$NAME.app"
  open "/Applications/$NAME.app"
  echo "Installed and launched: /Applications/$NAME.app"
fi
