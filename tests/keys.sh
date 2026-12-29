#!/bin/bash
# keys.sh <tinydroid binary> <image>: keys that stand for fingers and for other keys, as whoever sits at the window has chosen it for an app (core/src/keymap.rs), and the layer in which that is done.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); K=$T/d/data/system/keys/id.tinydroid.suite; N=0; F=0
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; if [ -n "$3" ]; then tail -20 $3; else grep -o 'touches: .*' $T/log | tail -${L:-12}; fi | cut -c1-300; fi; }
mkdir -p $T/d/data/app ${K%/*}; cp target/suite.apk $T/d/data/app/
run() { $B --sys $I --data $T/d --log 4 --locale en-US --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Touches;end' --script "until Touches 20000; wait 200; $1" > $T/log 2>&1; }
# what came of it, one after the other, without the moves in between
came() { grep -o 'touches: .*\.$' $T/log | grep -v ": move" | sed 's/touches: //; s/\.$//' | paste -sd'|'; }
# Ctrl+Shift+F9 opens the layer in which a map is made, and closes it again (E: without the keys that are held for it)
E="board 0 139 4097; board 1 139; wait 500"; Z="board 0 113 4096; board 0 59 4097; board 0 139 4097; board 1 139 4097; board 1 59; board 1 113; wait 300"
# lines that nobody understands do no harm
printf 'tap 51 0.25 0.5\nturbo 51 0.1 0.1\ntap 52 7 x\nswipe 33 0.5 0.75 0.5 0.25\nstick 19 21 20 22 0.25 0.75 0.1\nkey 38 66\ntap 4 0.5 0.5\n' > $K
run "board 0 51; board 0 51; wait 100; board 1 51"
ok "a key is a finger, once, for as long as it is down" "[ \"\$(came)\" = 'down 0: 0@180,640|up 0: 0@180,640' ]"
run "press 500 300 50; board 0 51; release 500 300; board 1 51"
ok "a finger of a key and that of the mouse" "[ \"\$(came)\" = 'down 0: 0@500,300|pointer_down 1: 0@500,300 1@180,640|pointer_up 0: 0@500,300 1@180,640|up 1: 1@180,640' ]"
run "board 0 19; wait 50; board 0 22; wait 50; board 1 19; board 1 22"
ok "a stick" "[ \"\$(came)\" = 'down 0: 0@180,960|up 0: 0@252,960' ] && grep -o 'move 0: .*' $T/log | paste -sd' ' | grep -q '0@180,888\..*0@231,909\..*0@252,960\.'"
run "board 0 33; board 1 33; wait 400"
ok "a swipe" "[ \"\$(came)\" = 'down 0: 0@360,960|up 0: 0@360,320' ] && [ \$(grep -c 'touches: move 0: 0@360' $T/log) -ge 3 ]"
run "board 0 38; board 1 38; board 0 30; board 1 30; key 51"
ok "another key, one without an entry, and one that a program sends" "[ \"\$(came)\" = 'key 66 down|key 66 up|key 30 down|key 30 up|key 51 down|key 51 up' ]"
run "board 0 51; tap 360 1230; board 1 51; board 0 51; board 1 51"
ok "whoever writes text has all keys, and no finger stays" "[ \"\$(came)\" = 'down 0: 0@180,640|pointer_down 1: 0@180,640 1@360,1230|pointer_up 1: 0@180,640 1@360,1230|up 0: 0@180,640|key 51 down|key 51 up' ]"
run "board 0 51; board 0 3; board 1 3; wait 300"
ok "an app that is left has no finger on it" "[ \"\$(came)\" = 'down 0: 0@180,640|up 0: 0@180,640' ]"
run "board 0 51; $E; board 0 51; board 1 51; $E; board 0 51; board 1 51"
ok "nor has one above which the layer opens" "[ \"\$(came)\" = 'down 0: 0@180,640|up 0: 0@180,640|down 0: 0@180,640|up 0: 0@180,640' ]"
run "board 0 51; rotate 1; wait 1000; board 1 51; board 0 51; board 1 51; rotate 0; wait 300"
ok "nor one that is held another way" "came | grep -qE '^down 0: 0@180,640(\|(up|cancel) 0: 0@[0-9,]+)?\|down 0: 0@320,360\|up 0: 0@320,360$'"
mv $K $T/map; for i in $(seq 0 10); do echo "tap $((29 + i)) 0.$((10 + i)) 0.5"; done > $K
run "$(for a in 0 1; do for i in $(seq 29 39); do echo "board $a $i;"; done; done) board 0 29; board 1 29"
ok "ten fingers, and no more" "[ \$(came | grep -o pointer_down | wc -l) = 9 ] && came | grep -qE '\|up 9: 9@137,640\|down 0: 0@72,640\|up 0: 0@72,640$'"
mv $T/map $K; echo off >> $K; run "board 0 51; board 1 51"
ok "a map that is off" "[ \"\$(came)\" = 'key 51 down|key 51 up' ]"

# the layer in which a map is made: it is above the app, which hears nothing of what is pressed and clicked there
has() { [ "$(paste -sd'|' $K)" = "$1" ]; }
# the middle of what says this on the screen
spot() { grep -a "W views: .* \"$1\" size" $T/log | tail -1 | sed -E 's/.* ([0-9]+),([0-9]+) ([0-9]+)x([0-9]+) .*/\1 \2 \3 \4/' | { read x y w h && echo "$((x + w / 2)) $((y + h / 2))"; }; }
rm $K; run "$E; views; board 0 35; board 1 35; tap 360 900; board 0 33; board 1 33; swipe 360 500 600 500 200; $E; board 0 35; wait 60; board 1 35; wait 100"
ok "a place and a swipe are made in the app" "has 'tap 35 0.5000 0.7031|swipe 33 0.5000 0.3906 0.8333 0.3906' && [ \"\$(came)\" = 'down 0: 0@360,900|up 0: 0@360,900' ]"
S=$(spot Stick); A=$(spot "Another key"); run "$E; tap $S; tap 180 1000; tap $A; board 0 38; board 1 38; board 0 66; board 1 66; $E"
ok "a stick and another key" "has 'tap 35 0.5000 0.7031|swipe 33 0.5000 0.3906 0.8333 0.3906|stick 51 29 47 32 0.2500 0.7813 0.1500|key 38 66'"
M=$(paste -sd'|' $K); run "$E; tap $A; board 0 36; board 1 36; $Z; board 0 36; board 1 36"
ok "Ctrl and Shift close the layer and are not chosen by that" "has '$M' && [ \"\$(came)\" = 'key 36 down|key 36 up' ]"
cp $K $T/map; run "$E; board 0 59; board 1 59; tap 100 400; $Z"
ok "but alone they are keys like others" "has '$M|tap 59 0.1389 0.3125'"; mv $T/map $K
run "$E; key 61; key 61; wait 300; say closes; $E"
ok "a field for text that gets the focus below the layer takes no key away from it" "[ \"\$(grep -oE 'typing [01]|== closes' $T/log | paste -sd' ')\" = '== closes typing 1' ]"
run "$E; board 0 35; board 1 35; tap 100 400; wait 200; views; board 0 4; board 1 4; $E"
ok "a key that is used already is asked about, and Esc leaves it as it is" "grep -q 'G is used already. Replace it?' $T/log && grep -q '^tap 35 0.5000 0.7031$' $K"
R=$(spot Replace); run "$E; board 0 35; board 1 35; tap 100 400; wait 200; tap $R; $E"
ok "and replaced" "grep -q '^tap 35 0.1389 0.3125$' $K && [ \$(grep -c ' 35 ' $K) = 1 ]"
run "$E; tap 100 400; wait 200; views; tap $R; $E"
ok "a circle that is clicked can be deleted" "grep -q 'Delete G?' $T/log && ! grep -q ' 35 ' $K && [ \$(wc -l < $K) = 3 ]"
# the page in the settings: it shows the app, its map is switched off and on again there, and from there the app opens with the layer above it. It counts what counts:
printf 'tap 40 0.5 NaN\ntap 41 1.5 0.5\nkey 42 1000\ntap 3 0.5 0.5\nswipe 4 0 0 1 1\n' >> $K
# (its line is the ninth that can be chosen in the settings)
page() { $B --sys $I --data $T/d --log 4 --locale en-US --open '/system/app/home.apk intent:#Intent;component=id.tinydroid.home/.Settings;end' --script "until Settings 20000; wait 300; $(printf 'key %d; ' 20 20 20 20 20 20 20 20 20 66) wait 700; $1" > $T/log 2>&1; }
page views; C=$(grep -a 'W views: .*CheckBox' $T/log | tail -1 | sed -E 's/.* ([0-9]+),([0-9]+) ([0-9]+)x([0-9]+) .*/\1 \2 \3 \4/' | { read x y w h && echo "$((x + w / 2)) $((y + h / 2))"; }); P=$(spot "6 keys")
ok "the page in the settings" "grep -q '\"Suite\" size' $T/log && [ -n \"$C\" ] && [ -n \"$P\" ]"
page "tap $C; views"; ok "a map is switched off" "grep -qx off $K && grep -q '\"Off\" size' $T/log"
page "tap $C; tap $P; wait 300; views"; ok "and on" "! grep -qx off $K && grep -q '\"Copy to another app\" size' $T/log"
page "tap $P; wait 300; tap $(spot Edit); until KeyEditor 20000; wait 300"
ok "from there the app opens, with the layer above it" "grep -q 'Drawn(\"KeyEditor' $T/log"

# ---- the page of --serve: something that speaks as it does. What a page has said of a key counts until it is gone, and a new one hears whether somebody writes text ----
for i in $(seq 29 38); do echo "tap $i 0.$((i - 19)) 0.5"; done > $K; Q=$(python3 -c 'import socket; print(socket.create_server(("127.0.0.1", 0)).getsockname()[1])')
$B --sys $I --data $T/d --log 4 --locale en-US --no-adb --serve $Q --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Touches;end' > $T/log 2>&1 & M=$!
timeout 100 python3 -B - $Q $T/log > $T/page 2>&1 <<'END'
import socket, sys, time; sys.path.insert(0, 'tests'); from adb import Page
port, log = int(sys.argv[1]), sys.argv[2]
def page():
    for _ in range(100):
        try: return Page(port)
        except OSError: time.sleep(.1)
def came(s, n=1, t=5):
    while t > 0:
        if open(log, errors='replace').read().count(f'touches: {s}.') >= n: return True
        time.sleep(.1); t -= .1
    return False
# whether somebody writes, as the page hears it next
def typing(p):
    try:
        while True:
            k, n = p.get(2); b = p.get(n if n < 126 else int.from_bytes(p.get(2 if n == 126 else 8), 'big'))
            if k & 15 == 1 and b.startswith(b'typing'): return b.decode()
    except socket.timeout: return 'nothing'
    except (EOFError, OSError): return typing(page())
def key(p, a, *l): [p.say(f'k {a} {k} 0') for k in l]
def finger(p, x, y): [p.say(f't {a} {x} {y}') for a in (0, 1)]
p = page()
for _ in range(100):
    key(p, 0, 62); key(p, 1, 62)
    if came('key 62 up', t=.2): break
def says(n, v): print(f'{n}: {v}', flush=True)
key(p, 0, 29); came('down 0: 0@72,640'); q = page(); says('another tab', came('up 0: 0@72,640'))
key(q, 0, 29); says('pressed again', came('down 0: 0@72,640', 2)); q.s.close(); says('closed', came('up 0: 0@72,640', 2))
p = page(); says('a new page', typing(p))
key(p, 0, *range(29, 39)); finger(p, 500, 300); key(p, 1, *range(29, 39)); p.say('w 360 500 0 -200 1'); says('the wheel after eleven fingers', came('down 0: 0@360,500'))
finger(p, 360, 1230); says('a field', typing(p)); p = page(); says('and a new page', typing(p))
key(p, 0, 3); key(p, 1, 3); says('another app', typing(p))
END
kill $M; wait $M 2> /dev/null
ok "a page that is gone holds no key, and a new one knows whether somebody writes" "[ \"\$(sed 's/.*: //' $T/page | paste -sd'|')\" = 'True|True|True|typing 0|True|typing 1|typing 1|typing 0' ]" $T/page
rm -rf $T; echo "$N ok, $F failed"; [ $F = 0 ]
