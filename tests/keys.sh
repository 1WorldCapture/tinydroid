#!/bin/bash
# keys.sh <tinydroid binary> <image>: keys that stand for fingers and for other keys, as whoever sits at the window has chosen it for an app (core/src/keymap.rs), and the layer in which that is done.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); K=$T/d/data/system/keys/id.tinydroid.suite; N=0; F=0
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; grep -o 'touches: .*' $T/log | tail -${L:-12} | cut -c1-200; fi; }
mkdir -p $T/d/data/app ${K%/*}; cp target/suite.apk $T/d/data/app/
run() { $B --sys $I --data $T/d --log 4 --locale en-US --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Touches;end' --script "wait 1500; $1" > $T/log 2>&1; }
# what came of it, one after the other, without the moves in between
came() { grep -o 'touches: .*\.$' $T/log | grep -v ": move" | sed 's/touches: //; s/\.$//' | paste -sd'|'; }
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
echo off >> $K; run "board 0 51; board 1 51"
ok "a map that is off" "[ \"\$(came)\" = 'key 51 down|key 51 up' ]"

# the layer in which a map is made: Ctrl+Shift+F9 opens it above the app, which hears nothing of what is pressed and clicked there, and closes it again
E="board 0 139 4097; board 1 139; wait 500"; has() { [ "$(paste -sd'|' $K)" = "$1" ]; }
# the middle of what says this on the screen
spot() { grep -a "W views: .* \"$1\" size" $T/log | tail -1 | sed -E 's/.* ([0-9]+),([0-9]+) ([0-9]+)x([0-9]+) .*/\1 \2 \3 \4/' | { read x y w h; echo "$((x + w / 2)) $((y + h / 2))"; }; }
rm $K; run "$E; views; board 0 35; board 1 35; tap 360 900; board 0 33; board 1 33; swipe 360 500 600 500 200; $E; board 0 35; wait 60; board 1 35; wait 100"
ok "a place and a swipe are made in the app" "has 'tap 35 0.5000 0.7031|swipe 33 0.5000 0.3906 0.8333 0.3906' && [ \"\$(came)\" = 'down 0: 0@360,900|up 0: 0@360,900' ]"
S=$(spot Stick); A=$(spot "Another key"); run "$E; tap $S; tap 180 1000; tap $A; board 0 38; board 1 38; board 0 66; board 1 66; $E"
ok "a stick and another key" "has 'tap 35 0.5000 0.7031|swipe 33 0.5000 0.3906 0.8333 0.3906|stick 51 29 47 32 0.2500 0.7813 0.1500|key 38 66'"
run "$E; board 0 35; board 1 35; tap 100 400; wait 200; views; board 0 4; board 1 4; $E"
ok "a key that is used already is asked about, and Esc leaves it as it is" "grep -q 'G is used already. Replace it?' $T/log && grep -q '^tap 35 0.5000 0.7031$' $K"
R=$(spot Replace); run "$E; board 0 35; board 1 35; tap 100 400; wait 200; tap $R; $E"
ok "and replaced" "grep -q '^tap 35 0.1389 0.3125$' $K && [ \$(grep -c ' 35 ' $K) = 1 ]"
run "$E; tap 100 400; wait 200; views; tap $R; $E"
ok "a circle that is clicked can be deleted" "grep -q 'Delete G?' $T/log && ! grep -q ' 35 ' $K && [ \$(wc -l < $K) = 3 ]"
# the page in the settings: it shows the app, its map is switched off and on again there, and from there the app opens with the layer above it
# (its line is the ninth that can be chosen in the settings)
page() { $B --sys $I --data $T/d --log 4 --locale en-US --open '/system/app/home.apk intent:#Intent;component=id.tinydroid.home/.Settings;end' --script "wait 1500; $(printf 'key %d; ' 20 20 20 20 20 20 20 20 20 66) wait 700; $1" > $T/log 2>&1; }
page views; C=$(grep -a 'W views: .*CheckBox' $T/log | tail -1 | sed -E 's/.* ([0-9]+),([0-9]+) ([0-9]+)x([0-9]+) .*/\1 \2 \3 \4/' | { read x y w h; echo "$((x + w / 2)) $((y + h / 2))"; }); P=$(spot "6 keys")
ok "the page in the settings" "grep -q '\"Suite\" size' $T/log && [ -n \"$C\" ] && [ -n \"$P\" ]"
page "tap $C; views"; ok "a map is switched off" "grep -qx off $K && grep -q '\"Off\" size' $T/log"
page "tap $C; tap $P; wait 300; views"; ok "and on" "! grep -qx off $K && grep -q '\"Copy to another app\" size' $T/log"
page "tap $P; wait 300; tap $(spot Edit); until KeyEditor 20000; wait 300"
ok "from there the app opens, with the layer above it" "grep -q 'Drawn(\"KeyEditor' $T/log"
rm -rf $T; echo "$N ok, $F failed"; [ $F = 0 ]
