#!/usr/bin/env bash
# Draws map.jpg from the finished map. Run it again after the map or the places change:
#
#   GODOT=<godot> bash modules/world/map_picture/build/draw_map.sh
#
# Needs Node.js, ffmpeg and a Chromium browser (Edge or Chrome, set BROWSER to its path).
# Takes about half a minute and a gigabyte of free space in the temporary folder.
set -e
cd "$(dirname "$0")/../../../.."
here=modules/world/map_picture
browser=${BROWSER:-/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Windows programs want C:/ paths.
if command -v cygpath > /dev/null; then work=$(cygpath -m "$work"); fi

"${GODOT:-godot}" --headless --path . --script "res://$here/build/read_map.gd" -- "$work" > "$work/log.txt" 2>&1
test -s "$work/map.json" || { cat "$work/log.txt"; exit 1; }
node --max-old-space-size=4000 "$here/build/draw_land.js" "$work"
ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s 4096x4096 -i "$work/land.rgb" "$work/land.png"
node "$here/build/draw_names.js" "$work"
"$browser" --headless=new --disable-gpu --no-first-run --user-data-dir="$work/browser" --hide-scrollbars \
	--allow-file-access-from-files --force-device-scale-factor=1 --window-size=4096,4096 \
	--screenshot="$work/map.png" "file:///${work#/}/map.html" > /dev/null 2>&1
ffmpeg -y -loglevel error -i "$work/map.png" -q:v 2 "$here/map.jpg"
echo "Drew $here/map.jpg"
