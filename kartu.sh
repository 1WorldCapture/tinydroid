#!/bin/bash
# kartu.sh <before|after>: the suite with the graphics driver of this computer (Mesa), then the same by the Windows program under Wine
cd "$(git rev-parse --show-toplevel)"; n=$1; export P=quick; L=/tmp/kartu; mkdir -p $L
say() { local w=$1 f=$2 r=$3; echo "GPU $n $w: $r; $(grep -a -o -m1 'the graphics card draws: .*' $f | cut -c1-110 || true)"; grep -aE 'Suite: .*: FAILED' $f | sed -E 's/.*Suite: //' | cut -c1-170 | sed "s/^/GPU $n $w    failed: /"; for t in 'one picture after a window' 'a picture has the size that'; do grep -a -m1 "Suite: $t" $f | sed -E 's/.*Suite: //' | cut -c1-140 | sed "s/^/GPU $n $w    /"; done; }
for w in "gpu 1" "gpu 2" direct cpu; do
  f=$L/$n-${w// /}.log; g=gpu; [ $w = cpu ] 2> /dev/null && g=cpu
  if [ "$w" = direct ]; then r=$(TINYDROID_GL=direct WEB=0 LOGTO=$f bash tests/suite.sh --gl gpu 2>&1 | tail -1); else r=$(WEB=0 LOGTO=$f bash tests/suite.sh --gl $g 2>&1 | tail -1); fi
  say "linux $w" $f "$r"
done
[ -f target/x86_64-pc-windows-gnu/quick/tinydroid.exe ] || exit 0
for w in gpu cpu; do f=$L/$n-wine-$w.log; r=$(LOGTO=$f bash tests/winsuite.sh --gl $w 2>&1 | tee $L/$n-wine-$w.out | tail -1); [ -f $f ] || cp $L/$n-wine-$w.out $f; say "wine $w" $f "$r"; done
exit 0
