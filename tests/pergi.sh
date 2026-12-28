#!/bin/bash
# pergi.sh <tinydroid binary> <image>: apps that go away and come back: what they have kept, and what the system tells them about their end.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); N=0; F=0
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; tail -${L:-6} $T/log | cut -c1-200; fi; }
mkdir -p $T/d/data/app; cp target/suite.apk $T/d/data/app/
# accounts that an app keeps by itself, from one life to the next
own() { $B --sys $I --data $T/d --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Rekening%24Tetap;end' --script "wait 1500" > $T/log 2>&1; }
own; ok "nobody has signed in with the app" "grep -q 'accounts: 0$' $T/log"
own; ok "and then somebody has" "grep -q 'accounts: 1 Tetap Ada pass-w0rd \"é\" 77 t-1$' $T/log"
ok "nobody else can read them" "[ \$(stat -c %a $T/d/data/system/akun-aplikasi) = 600 ]"
# settings and files that only an older version knew: nobody says a word about them, and nobody throws them away
printf 'google=1\ntoko=1\n' > $T/d/data/system/setelan; echo lama > $T/d/data/system/akun; own
ok "what an older version has left" "grep -q 'accounts: 1 Tetap Ada ' $T/log && ! grep -qiE 'google|toko' $T/log && [ \"\$(grep -xE 'google=1|toko=1' $T/d/data/system/setelan | xargs) \$(cat $T/d/data/system/akun)\" = 'google=1 toko=1 lama' ]"
# an app that falls ends, even if what it fell with cannot be printed
$B --sys $I --data $T/e --log 4 --prop debug.fall=1 target/suite.apk --script "wait 6000; say still there" > $T/log 2>&1
ok "an app that falls ends" "grep -q '^exit 10' $T/log && ! grep -q 'still there' $T/log"
# somebody goes home and comes back: what an app has kept is there again, but for what cannot be read
$B --sys $I --data $T/f --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Ulang%24Sisa;end' --app target/suite.apk --script "wait 1500; key 3; wait 1000; app id.tinydroid.suite; wait 1500" > $T/log 2>&1
ok "a page comes back with what can be read" "grep -q 'sisa: 5 false text \[1, two\] false false ends 13$' $T/log && ! grep -q '^ *[0-9.]* Crash' $T/log"
$B --sys $I --data $T/g --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Ulang%24Bawah;end' --app target/suite.apk --script "wait 1500; key 3; wait 1000; app id.tinydroid.suite; wait 1500" > $T/log 2>&1
ok "and with it the page that is seen behind it" "[ \"\$(grep -oE '(below|above): .*' $T/log | paste -sd'|')\" = 'below: new|above: new|below: stopped|above: again|below: again' ]"
# an app that cannot live with what it has kept opens anew, once, and nobody is told that it has stopped
$B --sys $I --data $T/h --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Ulang%24Gagal;end' --app target/suite.apk --script "wait 1500; key 3; wait 1000; app id.tinydroid.suite; wait 3000; say still there" > $T/log 2>&1
ok "an app that falls when it is brought back opens anew" "[ \$(grep -c 'falls: again' $T/log) = 1 ] && [ \$(grep -c 'it opens anew' $T/log) = 1 ] && ! grep -q '^ *[0-9.]* Crash' $T/log && grep -q 'Open(\"/data/app/suite.apk\")' $T/log && grep -q 'still there' $T/log"
$B --sys $I --data $T/h --log 4 --open '/data/app/suite.apk intent:#Intent;component=id.tinydroid.suite/.Ulang%24Gagal;end' --app target/suite.apk --script "wait 1500" > $T/log2 2>&1
ok "and can ask why it ended" "grep -q 'falls: new ends$' $T/log && grep -q 'falls: again ends 13$' $T/log && grep -q 'falls: new ends 4 13$' $T/log2"
rm -rf $T; echo "$N ok, $F failed"; [ $F = 0 ]
