#!/bin/sh
# app/build/Skydiver-<version>-macos-<arch>.dmg: Skydiver.app (with its brain),
# an Applications link and the Tarfase background, laid out without Finder
# scripting (dmgbuild writes the window settings directly).
#
#   app/scripts/bundle.sh && app/scripts/bundle-brain.sh && app/scripts/dmg.sh
set -eu
cd "$(dirname "$0")/.."
APP="build/Skydiver.app"
VERSION="$(plutil -extract CFBundleShortVersionString raw Resources/Skydiver-Info.plist)"
ARCH="$(uname -m)"
OUT="build/Skydiver-$VERSION-macos-$ARCH.dmg"
[ -x "$APP/Contents/Resources/brain/bin/python3" ] || { echo "dmg: no brain in $APP (run scripts/bundle-brain.sh)" >&2; exit 1; }
command -v uvx >/dev/null || { echo "dmg: uv is required (brew install uv)" >&2; exit 1; }

WORK="build/dmg"
rm -rf "$WORK"
mkdir -p "$WORK"
# The background is drawn by the app itself (no screen capture).
SKYDIVER_SOLID=1 "$APP/Contents/MacOS/Skydiver" --shot dmg --scale 1 --out "$WORK/bg.png" >/dev/null
SKYDIVER_SOLID=1 "$APP/Contents/MacOS/Skydiver" --shot dmg --scale 2 --out "$WORK/bg@2x.png" >/dev/null
tiffutil -cathidpicheck "$WORK/bg.png" "$WORK/bg@2x.png" -out "$WORK/background.tiff" >/dev/null

cat > "$WORK/settings.py" <<'PY'
app = defines["app"]
files = [app]
symlinks = {"Applications": "/Applications"}
icon_locations = {"Skydiver.app": (170, 200), "Applications": (490, 200)}
background = defines["background"]
window_rect = ((200, 140), (660, 420))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
icon_size = 112
text_size = 13
format = "ULFO"
filesystem = "HFS+"
PY

rm -f "$OUT"
uvx --quiet --from "dmgbuild==2.0.0" dmgbuild -s "$WORK/settings.py" \
  -D app="$APP" -D background="$WORK/background.tiff" "Skydiver" "$OUT"
hdiutil verify "$OUT" >/dev/null
( cd build && shasum -a 256 "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
echo "==> $OUT ($(du -h "$OUT" | cut -f1)), sha256 in $OUT.sha256"
