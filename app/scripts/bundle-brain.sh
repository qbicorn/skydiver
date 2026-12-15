#!/bin/sh
# Put the brain inside Skydiver.app, so the downloaded app needs no Python,
# no Xcode and no `make`: a relocatable CPython (python-build-standalone, via
# uv) with Skydiver and its pinned dependencies installed, in
# Skydiver.app/Contents/Resources/brain. The app finds it by itself
# (BrainLaunch.bundledPython) and runs it with -I (isolated: no PYTHONPATH,
# no user site, no working-directory imports) and -B (never writes bytecode
# into the signed app).
#
#   app/scripts/bundle-brain.sh [path/to/Skydiver.app]
#
# Needs uv (https://docs.astral.sh/uv/). Builds for this Mac's architecture.
set -eu
cd "$(dirname "$0")/../.."
ROOT="$PWD"
APP="${1:-app/build/Skydiver.app}"
PYVER="${SKYDIVER_BRAIN_PYTHON:-3.12}"
DEST="$APP/Contents/Resources/brain"

command -v uv >/dev/null || { echo "bundle-brain: uv is required (brew install uv)" >&2; exit 1; }
[ -d "$APP" ] || { echo "bundle-brain: $APP not found (run app/scripts/bundle.sh first)" >&2; exit 1; }

echo "==> relocatable Python $PYVER"
uv python install "$PYVER" >/dev/null
SRC="$(uv python find --managed-python "$PYVER")"
PYHOME="$(cd "$(dirname "$SRC")/.." && pwd -P)"
rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$PYHOME/." "$DEST/"
PY="$DEST/bin/python3"
LIB="$(echo "$DEST"/lib/python3.*)"
# uv marks its Pythons as externally managed; this copy is ours alone.
rm -f "$LIB/EXTERNALLY-MANAGED"

echo "==> install skydiver $(sed -n 's/^version = "\(.*\)"/\1/p' pyproject.toml) and its pinned dependencies"
uv pip install --quiet --no-cache --python "$PY" "$ROOT"

echo "==> trim"
rm -rf "$DEST/include" "$DEST/share" \
  "$LIB/test" "$LIB/idlelib" "$LIB/tkinter" "$LIB/turtledemo" "$LIB/ensurepip" "$LIB/lib2to3" \
  "$LIB/config-"*"/libpython"*".a" \
  "$DEST"/lib/tcl* "$DEST"/lib/tk* "$DEST"/lib/itcl* "$DEST"/lib/thread* "$DEST"/lib/libtcl* "$DEST"/lib/libtk* \
  "$LIB"/lib-dynload/_tkinter*
find "$DEST" -name "__pycache__" -type d -prune -exec rm -rf {} +
find "$DEST" -name "*.pyc" -delete
# pip's own copy is not needed at run time.
rm -rf "$LIB"/site-packages/pip "$LIB"/site-packages/pip-*.dist-info
# Bytecode now, so the first start is fast. unchecked-hash: Python never
# compares it with file times (a copy or a download changes those), so it
# never rewrites it inside the signed app. The app also runs the brain with -B.
"$PY" -I -m compileall -q -j 0 --invalidation-mode unchecked-hash "$LIB" >/dev/null 2>&1 || true

echo "==> sign every binary (ad-hoc unless SKYDIVER_SIGN_ID is set)"
SIGN_ID="${SKYDIVER_SIGN_ID:--}"
BRAIN_ENTS="app/Resources/Brain.entitlements"
if [ "$SIGN_ID" = "-" ]; then
  find "$DEST" -type f \( -name "*.so" -o -name "*.dylib" -o -perm -u+x \) | while read -r f; do
    if file "$f" | grep -q "Mach-O"; then codesign --force --sign - "$f" 2>/dev/null; fi
  done
else
  # Notarization: every Mach-O needs the Developer ID, the hardened runtime
  # and a secure timestamp. Libraries first, then the executables.
  find "$DEST" -type f \( -name "*.so" -o -name "*.dylib" \) | while read -r f; do
    if file "$f" | grep -q "Mach-O"; then codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$f"; fi
  done
  find "$DEST" -type f -perm -u+x ! -name "*.so" ! -name "*.dylib" | while read -r f; do
    if file "$f" | grep -q "Mach-O"; then
      codesign --force --options runtime --timestamp --entitlements "$BRAIN_ENTS" --sign "$SIGN_ID" "$f"
    fi
  done
fi

echo "==> smoke test"
"$PY" -I -B -m skydiver.cli --version
"$PY" -I -B -c "import skydiver.server.session, skydiver.memory.tarfase, mcp, PIL, websockets, Quartz; print('brain imports ok')"

# The app's seal covers Resources: sign it again around the new brain.
ENTS="app/Resources/Skydiver.entitlements"
if [ "$SIGN_ID" = "-" ]; then
  codesign --force --options runtime --entitlements "$ENTS" --sign - "$APP"
else
  codesign --force --options runtime --timestamp --entitlements "$ENTS" --sign "$SIGN_ID" "$APP"
fi
codesign --verify --strict "$APP"
echo "    brain: $(du -sh "$DEST" | cut -f1) in $DEST"
