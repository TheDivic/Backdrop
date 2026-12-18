#!/bin/bash
# Builds a universal (arm64 + x86_64) Backdrop.app in ./build (release, ad-hoc signed).
# Pass --zip to also produce build/Backdrop-<version>.zip for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="1.0"
ARCHS=(--arch arm64 --arch x86_64)

swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/Backdrop"
APP="build/Backdrop.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/Backdrop"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Backdrop</string>
    <key>CFBundleDisplayName</key><string>Backdrop</string>
    <key>CFBundleIdentifier</key><string>local.backdrop.Backdrop</string>
    <key>CFBundleExecutable</key><string>Backdrop</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--zip" ]]; then
    ZIP="build/Backdrop-$VERSION.zip"
    rm -f "$ZIP"
    ditto -c -k --keepParent "$APP" "$ZIP"
    echo "Packaged $ZIP"
fi
