#!/bin/bash
# suite.sh [more arguments for tinydroid]: run the tests that look at the runtime from inside of an app. DATA=<folder>: with that data, which stays
cd "$(dirname "$0")/.."
[ -f target/suite.apk ] && [ -z "$(find tests/suite tests/apk.sh -newer target/suite.apk -type f)" ] || bash tests/apk.sh tests/suite target/suite.apk > /dev/null || exit 1
D=$(mktemp -d); python3 -B tests/server.py > $D/port & S=$!
while [ ! -s $D/port ]; do sleep 0.05; done
TINYDROID_RAM=64 timeout ${T:-120} target/${P:-debug}/tinydroid target/suite.apk --sys ${SYS:-image} --data ${DATA:-$D/root} --net --sim id ${TINYDROID_GC:+--prop debug.diperiksa=1} --prop debug.port=$(cut -d" " -f1 $D/port) --prop debug.tls=$(cut -d" " -f2 $D/port) --prop debug.sig=$(java -jar ${BT:-${ALAT:-$HOME/tinydroid-alat}/android-15}/lib/apksigner.jar verify --print-certs target/suite.apk 2>/dev/null | sed -n 's/.*SHA-256 digest: //p') --log 4 "$@" --script "${SCRIPT:-suite ${MS:-90000}; shot $D/suite.png; mem}" > $D/log 2>&1
kill $S; grep -q "Suite: done" $D/log || [ -n "$SCRIPT" ] || echo " Suite: the end: FAILED, it did not get there" >> $D/log
awk '/Suite:|panick|Crash|paint: WRONG/ { n = 5; print substr($0, 1, 200); next } /^Caused/ { n = 5 } n > 0 { n--; print substr($0, 1, 160) }' $D/log; tail -1 $D/log
# web pages have an app and a script of their own; WEB=0 leaves them out
W="0 ok, 0 failed"; [ "${WEB:-1}" = 0 ] || [ -n "$SCRIPT" ] || { bash tests/web.sh > $D/web; sed '$d' $D/web; W=$(tail -1 $D/web); }
N=$(($(grep -c 'Suite: .*: ok' $D/log) + $(echo $W | cut -d' ' -f1))); F=$(($(grep -cE 'Suite: .*: FAILED|paint: WRONG' $D/log) + $(echo $W | cut -d' ' -f3)))
echo "$N ok, $F failed"; cp $D/log ${LOGTO:-/tmp/suite.log}; rm -rf $D; [ $F = 0 ]
