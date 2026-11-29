#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="CopyDeck"
EXECUTABLE_NAME="CopyDeck"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
DMG_STAGING="$DIST_DIR/dmg-staging"
DMG_PATH="$DIST_DIR/CopyDeck.dmg"

cd "$ROOT_DIR"

echo "1/5 Generating AppIcon.icns..."
swift "$ROOT_DIR/scripts/generate_icon.swift" "$ROOT_DIR/Resources/AppIcon.icns"

echo "2/5 Building release binary..."
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="$BIN_DIR/$EXECUTABLE_NAME"

if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: Built binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "3/5 Assembling $APP_NAME.app..."
rm -rf "$APP_BUNDLE" "$DMG_STAGING" "$DMG_PATH"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME"
strip -x "$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME" || true
cp "$ROOT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
printf "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

echo "4/5 Ad-hoc signing $APP_NAME.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "5/5 Creating $DMG_PATH..."
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$DMG_STAGING" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

rm -rf "$DMG_STAGING"

echo ""
echo "Done!"
du -sh "$APP_BUNDLE" "$DMG_PATH"
