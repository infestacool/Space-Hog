#!/usr/bin/env bash
# Builds "Space Hog.app", a zip and a DMG into ./dist using only the Xcode Command Line Tools.
#   scripts/build-app.sh               # build, sign, zip, DMG
#   scripts/build-app.sh --notarize    # ...and notarize + staple the app and the DMG
#   scripts/build-app.sh --install     # ...and copy the app to /Applications
# Flags combine. Signing uses the first "Developer ID Application" identity in your keychain
# (override with SIGN_IDENTITY=...; SIGN_IDENTITY=- forces ad-hoc). Notarizing uses the notarytool
# keychain profile named by NOTARY_PROFILE (default "space-hog"); create it once with:
#   xcrun notarytool store-credentials space-hog --apple-id YOU@example.com --team-id TEAMID
set -euo pipefail
cd "$(dirname "$0")/.."

NOTARIZE=0; INSTALL=0
for a in "$@"; do
  case "$a" in
    --notarize) NOTARIZE=1 ;;
    --install) INSTALL=1 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done
NOTARY_PROFILE="${NOTARY_PROFILE:-space-hog}"
if [[ -z "${SIGN_IDENTITY:-}" ]]; then
  SIGN_IDENTITY="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)"
  SIGN_IDENTITY="${SIGN_IDENTITY:--}"
fi
if [[ "$NOTARIZE" == 1 && "$SIGN_IDENTITY" == "-" ]]; then
  echo "❌ Notarizing needs a Developer ID Application certificate." >&2; exit 1
fi

APP="dist/Space Hog.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Universal binary: build each architecture, copy it out (they share an output dir), then lipo.
for arch in arm64 x86_64; do
  echo "🚀 Building release binary ($arch)…"
  swift build -c release --triple "$arch-apple-macosx14.0"
  cp "$(swift build -c release --triple "$arch-apple-macosx14.0" --show-bin-path)/SpaceHog" "$WORK/SpaceHog-$arch"
done
BIN="$WORK/SpaceHog"
lipo -create -output "$BIN" "$WORK/SpaceHog-arm64" "$WORK/SpaceHog-x86_64"

echo "🚀 Assembling app bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/SpaceHog"
cp Support/Info.plist "$APP/Contents/Info.plist"

echo "🚀 Drawing the icon…"
"$BIN" --render-icon "$WORK/icon.png"
ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z $size $size "$WORK/icon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z $double $double "$WORK/icon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

notarize() {  # notarize <file>: submit, wait, and fail loudly if Apple rejects it
  echo "🚀 Notarizing $(basename "$1") (this usually takes a few minutes)…"
  local out id status
  out="$(xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json)"
  id="$(/usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])' <<<"$out")"
  status="$(/usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin)["status"])' <<<"$out")"
  if [[ "$status" != "Accepted" ]]; then
    echo "❌ Notarization $status. Apple's log:" >&2
    xcrun notarytool log "$id" --keychain-profile "$NOTARY_PROFILE" >&2 || true
    exit 1
  fi
}

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  echo "🚀 Signing (ad-hoc; no Developer ID certificate found)…"
  codesign --force --sign - --timestamp=none "$APP" >/dev/null
else
  echo "🚀 Signing with $SIGN_IDENTITY (hardened runtime)…"
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict "$APP"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/Info.plist)"
ZIP="dist/Space-Hog-$VERSION.zip"
DMG="dist/Space-Hog-$VERSION.dmg"

if [[ "$NOTARIZE" == 1 ]]; then
  ditto -c -k --keepParent "$APP" "$WORK/notarize.zip"
  notarize "$WORK/notarize.zip"
  xcrun stapler staple "$APP"
fi

rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo "🚀 Packing the DMG…"
STAGE="$WORK/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "Space Hog" -srcfolder "$STAGE" -ov -format UDZO -fs HFS+ "$DMG" >/dev/null
if [[ "$SIGN_IDENTITY" != "-" ]]; then
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"
fi
if [[ "$NOTARIZE" == 1 ]]; then
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  spctl -a -vv -t install "$DMG"
fi

echo "✅ Built: $APP"
echo "✅ Zipped: $ZIP"
echo "✅ Disk image: $DMG"

if [[ "$INSTALL" == 1 ]]; then
  rm -rf "/Applications/Space Hog.app"
  cp -R "$APP" "/Applications/"
  echo "✅ Installed to /Applications/Space Hog.app"
fi
