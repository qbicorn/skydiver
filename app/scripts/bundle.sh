#!/bin/sh
# Build Skydiver.app and FixtureApp.app into app/build/.
#
#   scripts/bundle.sh                  release build, ad-hoc signature
#   SKYDIVER_CONFIG=debug scripts/bundle.sh debug build (faster, smaller disk use)
#   SKYDIVER_SIGN_ID="Developer ID Application: Name (TEAMID)" scripts/bundle.sh
#                                      Developer ID signature with hardened runtime
#                                      and a secure timestamp (ready to notarize)
#   SKYDIVER_LOCAL_SIGN=1 scripts/bundle.sh
#                                      stable self-signed identity from
#                                      local-identity.sh, so macOS keeps the app's
#                                      privacy permissions across rebuilds (this Mac only)
#
# Notarization is a separate, manual step (xcrun notarytool); this script never
# uploads anything.
set -eu
cd "$(dirname "$0")/.."

CONFIG="${SKYDIVER_CONFIG:-release}"
SIGN_ID="${SKYDIVER_SIGN_ID:-}"
OUT="build"
# A secure timestamp needs a certificate Apple's timestamp server accepts; a local one has none.
TIMESTAMP="--timestamp"
SIGN_KC=""
if [ -z "$SIGN_ID" ] && [ "${SKYDIVER_LOCAL_SIGN:-0}" = 1 ]; then
  SIGN_ID="$(scripts/local-identity.sh)"
  TIMESTAMP="--timestamp=none"
  SIGN_KC="$HOME/Library/Keychains/skydiver-signing.keychain-db"
  # codesign only finds identities on the user's keychain search list, so add
  # the signing keychain while this script runs and put the list back after.
  OLD_KCS="$(security list-keychains -d user)"
  trap 'eval "security list-keychains -d user -s $OLD_KCS"' EXIT
  eval "security list-keychains -d user -s $OLD_KCS \"\$SIGN_KC\""
fi

sign() {
  if [ -n "$SIGN_KC" ]; then codesign --keychain "$SIGN_KC" "$@"; else codesign "$@"; fi
}

echo "==> swift build -c $CONFIG (SkydiverApp, FixtureApp, skydiver-client)"
swift build -c "$CONFIG" --product SkydiverApp
swift build -c "$CONFIG" --product FixtureApp
swift build -c "$CONFIG" --product skydiver-client
BIN="$(swift build -c "$CONFIG" --show-bin-path)"

make_app() {
  name="$1"; exe="$2"; plist="$3"; ents="$4"; icon="${5:-}"
  app="$OUT/$name.app"
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
  cp "$BIN/$exe" "$app/Contents/MacOS/$name"
  cp "$plist" "$app/Contents/Info.plist"
  if [ -n "$icon" ]; then
    cp "$icon" "$app/Contents/Resources/$(basename "$icon")"
    # Tarfase brand: Geist fonts (OFL) and the in-app mark.
    cp -R Resources/Fonts "$app/Contents/Resources/Fonts"
    cp Resources/BrandMark.png Resources/BrandMark@2x.png "$app/Contents/Resources/"
  fi
  printf 'APPL????' > "$app/Contents/PkgInfo"
  if [ -n "$SIGN_ID" ]; then
    sign --force --options runtime "$TIMESTAMP" --entitlements "$ents" --sign "$SIGN_ID" "$app"
  else
    codesign --force --options runtime --entitlements "$ents" --sign - "$app"
  fi
  codesign --verify --strict "$app"
  echo "    built $app ($(codesign -dv "$app" 2>&1 | grep -E '^(Identifier|Signature)' | tr '\n' ' '))"
}

mkdir -p "$OUT"
make_app "Skydiver" SkydiverApp Resources/Skydiver-Info.plist Resources/Skydiver.entitlements Resources/AppIcon.icns
make_app "FixtureApp" FixtureApp Resources/FixtureApp-Info.plist Resources/FixtureApp.entitlements
# Headless client next to the apps, same signature.
cp "$BIN/skydiver-client" "$OUT/skydiver-client"
if [ -n "$SIGN_ID" ]; then
  sign --force --options runtime "$TIMESTAMP" --sign "$SIGN_ID" "$OUT/skydiver-client"
else
  codesign --force --options runtime --sign - "$OUT/skydiver-client"
fi

plutil -lint "$OUT/Skydiver.app/Contents/Info.plist" "$OUT/FixtureApp.app/Contents/Info.plist" >/dev/null
echo "==> done: $OUT/Skydiver.app $OUT/FixtureApp.app $OUT/skydiver-client"
if [ -z "$SIGN_ID" ]; then
  echo "    ad-hoc signed; set SKYDIVER_SIGN_ID to sign with a Developer ID (then notarize with xcrun notarytool)"
  echo "    rebuilding drops macOS permissions; SKYDIVER_LOCAL_SIGN=1 (make app-stable) keeps them"
fi
