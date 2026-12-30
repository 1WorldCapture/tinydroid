#!/bin/bash
# kunci2.sh <times> <byte|device>: on a computer that has three times as much to do as it can, somebody has the lock all the time: another program, or a device. Does a new one ever start?
cd "$(git rev-parse --show-toplevel)"; P=quick; . tools/dev/env.sh; T=$(mktemp -d); EXE=$(realpath "$EXE"); export DISPLAY=${DISPLAY:-:77} TINYDROID_GL=cpu; H=$(realpath target/hello.apk)
now() { echo $(($(date +%s%N) / 1000000)); }
till() { local e=$(($(now) + $1 * 1000)); shift; until eval "$1"; do [ $(now) -gt $e ] && return 1; sleep .05; done; }
w() { local e=$1 d=$2; shift 2; EXE=$e T=${S:-60} bash tools/dev/win.sh $T/$d "$@"; }
byte() { python3 -c "import fcntl, sys, time; f = open(sys.argv[1], 'r+b'); fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB, 1, 0x70000000 << 32); print('got it', flush=True); time.sleep(float(sys.argv[2]))" "${WINEPREFIX:-$HOME/.wine}/drive_c/windows/system32/shell32.dll" $1 2>&1; }
for i in $(seq $(($(nproc) * 3))); do while :; do :; done & done
if [ "$2" = device ]; then
  mkdir -p $T/w/data/app; cp $H $T/w/data/app/hello.apk; S=3000 w "$EXE" w --serve 0 > $T/w.log 2>&1 & a=$!
  till 120 "grep -qs localhost $T/w.log" || { echo "HELD device: it did not come: $(tail -2 $T/w.log | tr '\r\n' '  ')"; exit 1; }
else python3 -c "import fcntl, sys, time; f = open(sys.argv[1], 'r+b'); fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB, 1, 0x70000000 << 32); print('got it', flush=True); time.sleep(3000)" "$WINEPREFIX/drive_c/windows/system32/shell32.dll" > $T/byte.log 2>&1 & a=$!; till 20 "grep -qx 'got it' $T/byte.log" || { echo "HELD byte: no lock"; exit 1; }; fi
for k in $(seq $1); do
  s=$(now); w "$EXE" x$k --serve 0 > $T/x$k.log 2>&1; r=$?; t=$(($(now) - s))
  echo "HELD $2 $k: ends with $r after $t ms, its folder: $([ -e $T/x$k ] && echo THERE || echo none), the lock: $(byte 0 | grep -qx 'got it' && echo FREE || echo held), who has it: $(kill -0 $a 2> /dev/null && echo there || echo GONE)"; rm -rf $T/x$k
done
pkill -9 -f "$T/"; kill $(jobs -p) 2> /dev/null; exit 0
