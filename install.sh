#!/bin/bash
# Install 番茄钟.app into ~/Applications and register it with LaunchServices / Spotlight.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="番茄钟"
SRC="dist/$APP_NAME.app"
DEST_DIR="$HOME/Applications"
DEST="$DEST_DIR/$APP_NAME.app"

[ -d "$SRC" ] || { echo "missing $SRC, run ./build.sh first" >&2; exit 1; }

mkdir -p "$DEST_DIR"
rm -rf "$DEST"
cp -R "$SRC" "$DEST"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
[ -x "$LSREGISTER" ] && "$LSREGISTER" -f "$DEST" >/dev/null 2>&1 || true
mdimport "$DEST" >/dev/null 2>&1 || true

# Drop the build copy so Spotlight does not list the app twice.
rm -rf "$SRC"

echo "installed: $DEST"
