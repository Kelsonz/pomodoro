#!/bin/bash
# Build, sign (ad-hoc), and package 番茄钟.app into a DMG + ZIP with checksums.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="番茄钟"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
APP="dist/$APP_NAME.app"
STAGE="dist/stage"
DMG="dist/$APP_NAME-$VERSION.dmg"
ZIP="dist/$APP_NAME-$VERSION.zip"

./build.sh

echo "==> verifying signature"
codesign --verify --deep "$APP" 2>/dev/null || { echo "signature verify failed"; exit 1; }
/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist"

echo "==> staging"
rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"

echo "==> dmg"
rm -f "$DMG"
hdiutil create -volname "$APP_NAME $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

echo "==> zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "==> checksums"
(cd dist && shasum -a 256 "$APP_NAME-$VERSION.dmg" "$APP_NAME-$VERSION.zip" > SHA256SUMS.txt && cat SHA256SUMS.txt)

echo "==> done: $DMG"
