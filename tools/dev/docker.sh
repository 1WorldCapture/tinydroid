#!/bin/bash
set -eu
. "$(dirname "$0")/env.sh"
storage=${STORAGE:-$R/storage}
test -x "$BIN" && test -f "$SYS/system/framework/tinydroid.dex" && test -f "$SYS/system/app/home.apk" || {
    echo 'Build Tinydroid and its system image first (docs/building.md).' >&2
    exit 1
}
mkdir -p "$storage"
if [ "$#" = 0 ]; then set -- --serve 8080; fi
exec docker run --rm --init --network host --user "$(id -u):$(id -g)" --cap-drop ALL --security-opt no-new-privileges \
    -v /dev/full:/dev/full -v "$(realpath "$BIN"):/tinydroid:ro" -v "$(realpath "$SYS"):/image:ro" -v "$(realpath "$storage"):/storage" \
    debian:trixie-slim /tinydroid --sys /image --data /storage --no-adb "$@"
