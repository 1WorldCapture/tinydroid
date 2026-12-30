#!/bin/bash
# kunci.sh <times> [busy]: a device under Wine is killed as tests/one.sh does it. What does somebody hear who asks for its lock at once, as the test does, and how long is it still there?
# Every second time the end of the test follows as it is repaired: wait until the lock is free, take it, and a new device has to end with 3.
cd "$(git rev-parse --show-toplevel)"; P=quick; . tools/dev/env.sh; T=$(mktemp -d); EXE=$(realpath "$EXE"); export DISPLAY=${DISPLAY:-:77} TINYDROID_GL=cpu; H=$(realpath target/hello.apk)
now() { echo $(($(date +%s%N) / 1000000)); }
till() { local e=$(($(now) + $1 * 1000)); shift; until eval "$1"; do [ $(now) -gt $e ] && return 1; sleep .05; done; }
w() { local e=$1 d=$2; shift 2; EXE=$e T=${S:-100} bash tools/dev/win.sh $T/$d "$@"; }
byte() { python3 -c "import fcntl, sys, time; f = open(sys.argv[1], 'r+b'); fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB, 1, 0x70000000 << 32); print('got it', flush=True); time.sleep(float(sys.argv[2]))" "${WINEPREFIX:-$HOME/.wine}/drive_c/windows/system32/shell32.dll" $1 2>&1; }
cat > $T/ask.py <<'P'
import fcntl, sys, time
t0 = float(sys.argv[2]) / 1000; f = open(sys.argv[1], 'r+b'); a = time.time(); first = None; n = 0
while True:
    n += 1
    try: fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB, 1, 0x70000000 << 32); break
    except OSError as e: first = first or type(e).__name__
    if time.time() - t0 > 30: print('the lock is still there after 30 s'); sys.exit(1)
    time.sleep(.001)
print(f'the first answer: {first or "got it"}, {1000 * (a - t0):.0f} ms after the kill; free after {1000 * (time.time() - t0):.0f} ms')
P
[ -z "$2" ] || for i in $(seq $(($(nproc) * 3))); do while :; do :; done & done
for k in $(seq $1); do
  rm -rf $T/w; mkdir -p $T/w/data/app; cp $H $T/w/data/app/hello.apk
  w "$EXE" w --serve 0 > $T/w.log 2>&1 & a=$!
  till 90 "grep -qs localhost $T/w.log" || { echo "LOCK${2:+ busy} $k: the device did not come: $(tail -2 $T/w.log | tr '\r\n' '  ')"; pkill -9 -f "Z:$T/w( |\$)"; wait $a 2> /dev/null; continue; }
  sleep 1; pkill -9 -f "Z:$T/w( |\$)"; t=$(now); wait $a 2> /dev/null
  if [ $((k % 2)) = 1 ]; then echo "LOCK${2:+ busy} $k: $(python3 $T/ask.py "$WINEPREFIX/drive_c/windows/system32/shell32.dll" $t)"
  else
    till 10 "byte 0 | grep -qx 'got it'"; byte 9 > $T/byte.log & b=$!; till 5 "grep -qx 'got it' $T/byte.log"; s=$(now); w "$EXE" x5 --serve 0 > $T/x5.log 2>&1; r=$?
    echo "LOCK${2:+ busy} $k: repaired: the lock: $(tail -1 $T/byte.log); the new device ends with $r after $(($(now) - s)) ms, its folder: $([ -e $T/x5 ] && echo THERE || echo none)"; wait $b; rm -rf $T/x5
  fi
done
pkill -9 -f "$T/"; kill $(jobs -p) 2> /dev/null; exit 0
