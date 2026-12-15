#!/bin/sh
# The public release: Skydiver.app signed with a Developer ID, notarized by
# Apple and stapled, inside a signed, notarized and stapled DMG. Opens with a
# normal double-click on any Mac, no "Apple cannot check it" warning.
#
#   make release
#
# One-time setup (needs an Apple Developer Program membership):
#   1. Xcode > Settings > Accounts > Manage Certificates > + > Developer ID Application
#      (or create it at developer.apple.com and double-click the .cer).
#   2. Save notarization credentials in your login Keychain, once:
#        xcrun notarytool store-credentials skydiver \
#          --apple-id <your Apple ID> --team-id <TEAMID> --password <app-specific password>
#      (app-specific password from account.apple.com > Sign-In and Security),
#      or with an App Store Connect API key: --key AuthKey_XXXX.p8 --key-id XXXX --issuer <uuid>.
#
# SKYDIVER_SIGN_ID picks the identity when there is more than one Developer ID;
# SKYDIVER_NOTARY_PROFILE names the stored credentials (default: skydiver).
# The only upload is to Apple's notary service.
set -eu
cd "$(dirname "$0")/.."
PROFILE="${SKYDIVER_NOTARY_PROFILE:-skydiver}"

fail() { printf 'release: %s\n' "$1" >&2; exit 1; }

if [ -z "${SKYDIVER_SIGN_ID:-}" ]; then
  SKYDIVER_SIGN_ID="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)"
fi
[ -n "$SKYDIVER_SIGN_ID" ] || fail "no \"Developer ID Application\" certificate in your keychain.
  It needs an Apple Developer Program membership. See the top of app/scripts/release.sh."
case "$SKYDIVER_SIGN_ID" in "Developer ID Application:"*) ;; *) fail "SKYDIVER_SIGN_ID must be a Developer ID Application identity, not: $SKYDIVER_SIGN_ID" ;; esac
xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 || fail "no notarization credentials named \"$PROFILE\".
  Run once: xcrun notarytool store-credentials $PROFILE --apple-id <Apple ID> --team-id <TEAMID> --password <app-specific password>"
export SKYDIVER_SIGN_ID
echo "==> signing as: $SKYDIVER_SIGN_ID"

notarize() {
  echo "==> notarizing $(basename "$1") (Apple usually answers in a few minutes)"
  out="$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait --output-format json)" || true
  status="$(printf '%s' "$out" | /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin).get("status",""))' 2>/dev/null || true)"
  if [ "$status" != "Accepted" ]; then
    id="$(printf '%s' "$out" | /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' 2>/dev/null || true)"
    [ -n "$id" ] && xcrun notarytool log "$id" --keychain-profile "$PROFILE" >&2 || printf '%s\n' "$out" >&2
    fail "Apple did not accept $(basename "$1") (status: ${status:-unknown}); the log above lists each problem."
  fi
}

scripts/bundle.sh
scripts/bundle-brain.sh

APP="build/Skydiver.app"
codesign --verify --deep --strict "$APP"
ZIP="build/Skydiver-notarize.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
notarize "$ZIP"
rm -f "$ZIP"
xcrun stapler staple "$APP"

scripts/dmg.sh
VERSION="$(plutil -extract CFBundleShortVersionString raw Resources/Skydiver-Info.plist)"
DMG="build/Skydiver-$VERSION-macos-$(uname -m).dmg"
codesign --force --timestamp --sign "$SKYDIVER_SIGN_ID" "$DMG"
notarize "$DMG"
xcrun stapler staple "$DMG"

echo "==> Gatekeeper check"
spctl --assess --type execute -vv "$APP"
spctl --assess --type open --context context:primary-signature -vv "$DMG"
xcrun stapler validate "$DMG"
( cd build && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256" )
echo "==> $DMG is signed, notarized and stapled. Upload it as Skydiver.dmg."
