#!/bin/bash
# Builds SkyDash.zip: a ready-to-copy PortMaster port of the handheld version.
# Needs: zip.  Run from anywhere:  bash handheld/build.sh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/dist"
rm -rf "$OUT" && mkdir -p "$OUT/skydash"
# the game itself, as a .love file (a zip with main.lua at the top)
(cd "$HERE/game" && zip -9 -q -X -r "$OUT/skydash/skydash.love" . -x '.*')
cp "$HERE/port/skydash/"* "$OUT/skydash/"
cp "$HERE/README.md" "$OUT/skydash/README.md"
cp "$HERE/port/Sky Dash.sh" "$OUT/"
chmod +x "$OUT/Sky Dash.sh"
rm -f "$HERE/SkyDash.zip"
(cd "$OUT" && zip -9 -q -X -r "$HERE/SkyDash.zip" "Sky Dash.sh" skydash)
rm -rf "$OUT"
echo "Built $HERE/SkyDash.zip"
