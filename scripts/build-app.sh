#!/usr/bin/env bash
# Builds "Disk Goblin.app" into ./dist using only the Xcode Command Line Tools.
#   scripts/build-app.sh            # build dist/Disk Goblin.app
#   scripts/build-app.sh --install  # ...and copy it to /Applications
set -euo pipefail
cd "$(dirname "$0")/.."

APP="dist/Disk Goblin.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Universal binary: build each architecture, copy it out (they share an output dir), then lipo.
for arch in arm64 x86_64; do
  echo "🧌 Building release binary ($arch)…"
  swift build -c release --triple "$arch-apple-macosx14.0"
  cp "$(swift build -c release --triple "$arch-apple-macosx14.0" --show-bin-path)/DiskGoblin" "$WORK/DiskGoblin-$arch"
done
BIN="$WORK/DiskGoblin"
lipo -create -output "$BIN" "$WORK/DiskGoblin-arm64" "$WORK/DiskGoblin-x86_64"

echo "🧌 Assembling app bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DiskGoblin"
cp Support/Info.plist "$APP/Contents/Info.plist"

echo "🧌 Drawing the icon…"
"$BIN" --render-icon "$WORK/icon.png" --skin spaceHog
ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z $size $size "$WORK/icon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z $double $double "$WORK/icon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

echo "🧌 Signing (ad-hoc)…"
codesign --force --sign - --timestamp=none "$APP" >/dev/null

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/Info.plist)"
ZIP="dist/Disk-Goblin-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo "✅ Built: $APP"
echo "✅ Zipped: $ZIP"

if [[ "${1:-}" == "--install" ]]; then
  rm -rf "/Applications/Disk Goblin.app"
  cp -R "$APP" "/Applications/"
  echo "✅ Installed to /Applications/Disk Goblin.app"
fi
