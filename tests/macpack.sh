#!/bin/bash
set -eo pipefail
Z=$(realpath "$1"); mkdir -p "$2"; O=$(realpath "$2"); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
unzip -q -d "$T" "$Z"; D=$(echo "$T"/tinydroid-macos-*); cd "$D"
for f in tinydroid TinyDroidWindow libEGL.dylib libGLESv2.dylib; do codesign -v "$f"; done
otool -L tinydroid TinyDroidWindow ./*.dylib | grep $'\t' | grep -vE '^\t(/usr/lib/|/System/Library/|@rpath/lib(EGL|GLESv2)\.dylib)' && { echo "it needs something that a Mac does not have"; exit 1; } || true
./TinyDroidWindow --test
./tinydroid --sys image --data "$T/a" --no-adb --no-stats --script "until Home 30000; idle 5000; shot $O/home.png; mem" | tail -5
[ -s "$O/home.png" ]
TINYDROID_WINDOW=$D/TinyDroidWindow ./tinydroid --sys image --data "$T/b" --no-adb --no-stats > "$O/window.log" 2>&1 & p=$!
sleep 20; kill -0 $p || { echo "it has ended"; cat "$O/window.log"; exit 1; }
screencapture -x "$O/window.png"; ps -o rss=,comm= -p "$p" -p "$(pgrep -f "$D/TinyDroidWindow" | head -1)"; kill $p; wait $p || true
