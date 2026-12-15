#!/bin/sh
# Install Skydiver on your Mac:
#
#   curl -fsSL https://qbicorn.github.io/skydiver/install.sh | sh
#
# Downloads the latest Skydiver.dmg from GitHub releases, checks its SHA-256
# against the release's SHA256SUMS.txt, copies Skydiver.app to /Applications
# (or ~/Applications when /Applications is not writable) and opens it.
# Nothing else is installed or changed. Source: https://github.com/qbicorn/skydiver
set -eu

REPO="qbicorn/skydiver"
BASE="https://github.com/$REPO/releases/latest/download"

say() { printf '\033[38;2;195;245;60m==>\033[0m %s\n' "$1"; }
fail() { printf 'skydiver install: %s\n' "$1" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "Skydiver runs on macOS only."
major="$(sw_vers -productVersion | cut -d. -f1)"
[ "$major" -ge 14 ] 2>/dev/null || fail "Skydiver needs macOS 14 or later (this Mac: $(sw_vers -productVersion))."
[ "$(uname -m)" = "arm64" ] || fail "this build is for Apple silicon. On an Intel Mac, build from source: https://github.com/$REPO#build-from-source"

tmp="$(mktemp -d)"
mnt="$tmp/mnt"
cleanup() { hdiutil detach "$mnt" -quiet >/dev/null 2>&1 || true; rm -rf "$tmp"; }
trap cleanup EXIT INT TERM

say "Downloading Skydiver"
curl -fL --progress-bar -o "$tmp/Skydiver.dmg" "$BASE/Skydiver.dmg"
curl -fsSL -o "$tmp/SHA256SUMS.txt" "$BASE/SHA256SUMS.txt"

say "Checking SHA-256"
want="$(awk '$2 == "Skydiver.dmg" { print $1 }' "$tmp/SHA256SUMS.txt")"
got="$(shasum -a 256 "$tmp/Skydiver.dmg" | cut -d' ' -f1)"
[ -n "$want" ] && [ "$want" = "$got" ] || fail "checksum mismatch (expected $want, got $got). Nothing was installed."

dest="${SKYDIVER_INSTALL_DIR:-/Applications}"
[ -w "$dest" ] || { dest="$HOME/Applications"; mkdir -p "$dest"; }

if pgrep -xq Skydiver; then
  say "Quitting the running Skydiver"
  osascript -e 'tell application "Skydiver" to quit' >/dev/null 2>&1 || true
  sleep 1
fi

say "Installing to $dest"
hdiutil attach -nobrowse -readonly -quiet -mountpoint "$mnt" "$tmp/Skydiver.dmg"
rm -rf "$dest/Skydiver.app"
ditto "$mnt/Skydiver.app" "$dest/Skydiver.app"
codesign --verify --strict "$dest/Skydiver.app" || fail "the installed app's signature does not verify."

[ "${SKYDIVER_NO_OPEN:-0}" = 1 ] && { say "Installed $dest/Skydiver.app"; exit 0; }
say "Opening Skydiver. Two setup steps, then hold Control-Space and talk."
open "$dest/Skydiver.app"
