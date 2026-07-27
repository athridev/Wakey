#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h}"
BUILD_DIR="$PROJECT_DIR/.build"
DIST_DIR="$PROJECT_DIR/dist"
APP_DIR="$DIST_DIR/Wakey.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
ICON_SOURCE="$PROJECT_DIR/Resources/AppIcon.png"

cd "$PROJECT_DIR"
swift build -c release

rm -rf "$APP_DIR" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BUILD_DIR/release/Wakey" "$MACOS_DIR/Wakey"
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ICON_SOURCE" "$RESOURCES_DIR/AppIcon.png"

mkdir -p "$ICONSET_DIR"
for base in 16 32 128 256 512; do
    sips -z "$base" "$base" "$ICON_SOURCE" \
        --out "$ICONSET_DIR/icon_${base}x${base}.png" >/dev/null
    retina=$((base * 2))
    sips -z "$retina" "$retina" "$ICON_SOURCE" \
        --out "$ICONSET_DIR/icon_${base}x${base}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"

codesign --force --deep --sign - \
    --entitlements "$PROJECT_DIR/Resources/Wakey.entitlements" \
    "$APP_DIR"

echo "$APP_DIR"
