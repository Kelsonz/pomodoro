#!/bin/bash
# Build 番茄钟.app from source into ./dist
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="番茄钟"
EXE_NAME="Pomodoro"
APP="dist/$APP_NAME.app"
ARCH="$(uname -m)"
MIN_MACOS="13.0"

rm -rf "$APP" dist/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" .build .tmp

echo "==> compiling"
mkdir -p .build/bin

build_arch() {
  local arch="$1"
  TMPDIR="$PWD/.tmp" swiftc -O -swift-version 5 main.swift Heatmap.swift Glass.swift Settings.swift \
    -o ".build/bin/Pomodoro-$arch" \
    -target "$arch-apple-macosx$MIN_MACOS" \
    -module-cache-path "$PWD/.build/ModuleCache" \
    -framework Cocoa -framework UserNotifications -framework EventKit
}

build_arch arm64
build_arch x86_64
lipo -create -output "$APP/Contents/MacOS/$EXE_NAME" \
  ".build/bin/Pomodoro-arm64" ".build/bin/Pomodoro-x86_64"

cp Info.plist "$APP/Contents/Info.plist"
[ -f LICENSE ] && cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
[ -f NOTICE ] && cp NOTICE "$APP/Contents/Resources/NOTICE.txt"

echo "==> icon"
if [ ! -f AppIcon-1024.png ]; then
  python3 make_icon.py
fi
ICONSET="dist/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" AppIcon-1024.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" AppIcon-1024.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

echo "==> signing (ad-hoc)"
# Documents can be synced by File Provider, which occasionally re-adds
# FinderInfo xattrs mid-build; clean and retry until codesign accepts.
signed=0
for attempt in 1 2 3 4 5 6; do
  xattr -cr "$APP"
  if codesign --force --sign - --identifier com.kelsonz.pomodoro.timer "$APP" 2>/dev/null; then
    if codesign --verify --deep "$APP" 2>/dev/null; then
      signed=1
      break
    fi
  fi
  sleep 1
done
if [ "$signed" -ne 1 ]; then
  echo "ERROR: ad-hoc signing failed after retries"
  codesign --force --sign - --identifier com.kelsonz.pomodoro.timer "$APP"
  exit 1
fi

touch dist/.metadata_never_index   # keep build output out of Spotlight results

echo "==> built: $APP"
