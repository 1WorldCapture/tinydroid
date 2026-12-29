#!/bin/bash
# keys.sh <tinydroid binary> <image>: keys that stand for fingers and for other keys, as whoever sits at the window has chosen it for an app (core/src/keymap.rs), and the layer in which that is done.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); K=$T/d/data/system/keys/id.tinydroid.suite; N=0; F=0
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; grep -o 'touches: .*' $T/log | tail -${L:-12} | cut -c1-200; fi; }
mkdir -p $T/d/data/app ${K%/*}; cp target/suite.apk $T/d/data/app/
run() { $B --sys $I --data $T/d --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Touches;end' --script "wait 1500; $1" > $T/log 2>&1; }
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
rm -rf $T; echo "$N ok, $F failed"; [ $F = 0 ]
