#!/bin/bash
# one.sh [linux] [web] [wine]: a computer has one device (host/src/one.rs). A second start ends with code 3, whatever its folder, its name and its arguments are; nobody slips in while the
# device goes over to another app; one that was killed makes room at once; and what scripts start waits for its turn. web: two tabs of the version for browsers, with the browser that is
# on this computer. wine: the same with the Windows program, if there is one (EXE; docs/building.md) and its image (tools/dev/winimage.sh). From outside: BIN or P, SYS, O (logs)
cd "$(dirname "$0")/.."; [ -n "$P" ] && BIN=${BIN:-$PWD/target/$P/tinydroid}; . tools/dev/env.sh; B=$(realpath "$BIN"); SYS=$(realpath "$SYS"); T=$(mktemp -d); O=$(realpath -m "${O:-target/one}"); N=0; F=0
trap 'pkill -9 -f "$T/"; rm -rf "$T"' EXIT; mkdir -p "$O"; rm -f "$O"/*.log
H=$(realpath -m target/hello.apk); [ -f $H ] && [ -z "$(find tests/hello -newer $H -type f)" ] || bash tests/apk.sh tests/hello $H > $O/apk.log 2>&1 || { tail -5 $O/apk.log; exit 1; }
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1${3:+: $(tail -3 "$3" 2> /dev/null | tr '\r\n' '  ' | cut -c1-300)}"; fi; }
now() { echo $(($(date +%s%N) / 1000000)); }
# wait until something is so, for so many s
till() { local e=$(($(now) + $1 * 1000)); shift; until eval "$1"; do [ $(now) -gt $e ] && return 1; sleep .05; done; }
# one attempt after the other for as long as there is a file $T/try: with which codes do they end?
others() { local i; for i in $(seq $1); do while [ -e $T/try ]; do "${@:2}" > $T/other$i.log 2>&1; echo $? >> $T/codes; done & done; }
only3() { [ "$(sort -u $T/codes)" = 3 ] && [ $(wc -l < $T/codes) -ge $1 ]; }

t_linux() {
  # a device that stays, with a folder of its own
  dev() { local d=$1; shift; "$B" --sys $SYS --data $T/$d --no-adb --serve 0 "$@" > $O/$d.log 2>&1 & }
  up() { till ${2:-10} "grep -q localhost $O/$1.log"; }
  # which folder, which program, which arguments
  again() { local n=$1 d=$2 b=$3; shift 3; timeout 20 "$b" --sys $SYS --data $T/$d --no-adb --serve 0 "$@" > $O/$n.log 2>&1; echo $? > $T/$n.code; }
  dev a; local a=$!; ok "a device starts" "up a" $O/a.log
  cp "$B" "$T/something else"
  local l=(); again same a "$B" & l+=($!); again folder b "$B" & l+=($!); again copy c "$T/something else" & l+=($!); again after d "$B" --age 5 --fds 3,4 --adb-fds 5 & l+=($!); TINYDROID_DATA=$T/a again names e "$B" & l+=($!); wait ${l[@]}
  for n in same folder copy after names; do ok "a second start: $n" "[ \$(cat $T/$n.code) = 3 ]" $O/$n.log; done
  ok "and it touches nothing" "[ -z \"\$(ls -d $T/[bcde] 2> /dev/null)\" ]"
  "$B" --program < /dev/null > $O/program.log 2>&1; ok "nobody else starts a program of an app" "[ $? = 3 ]" $O/program.log
  ok "the first one goes on" "kill -0 $a"
  kill -9 $a; dev b; a=$!; ok "one that was killed makes room at once" "up b 3 && kill -0 $a" $O/b.log
  kill -9 $a; wait $a 2> /dev/null
  # somebody has the name and passes it on; and then those whom he starts call for it themselves
  ok "passing it on does not help" "timeout 60 python3 - '$B' '$SYS' '$T' > $O/wrapper.log 2>&1" $O/wrapper.log <<'END'
import atexit, socket, subprocess, sys, time
b, image, t = sys.argv[1:]; every = []; atexit.register(lambda: [p.kill() for p in every])
def start(n, args=None, **k): p = subprocess.Popen([b, *(args or ['--sys', image, '--data', f'{t}/{n}', '--no-adb', '--serve', '0'])], stdin=subprocess.DEVNULL, **k); every.append(p); return p
s = socket.socket(socket.AF_UNIX); s.bind('\0tinydroid'); s.listen(9); has = dict(pass_fds=[s.fileno()])
l = [start(f'w{i}', **has) for i in range(4)] + [start('w', args=['--program'], **has)]
assert [p.wait(20) for p in l] == [3] * 5, 'it was enough to have it'
one = start('w5', preexec_fn=lambda: s.listen(9), **has); time.sleep(1.5); assert one.poll() is None, 'the one that listens is the device'
two = start('w6', preexec_fn=lambda: s.listen(9), **has); assert one.wait(9) == 3, 'two of them'
time.sleep(.5); assert two.poll() is None, 'none of them'; two.kill(); two.wait(); s.close()
# many at the same moment
for i in range(3):
    l = [start(f'm{i}{k}') for k in range(6)]; time.sleep(2.2); r = [p.poll() for p in l]; [p.kill() for p in l]; [p.wait() for p in l]
    assert sorted(r, key=str) == [3] * 5 + [None], f'at the same moment: {r}'
END
  # from the home screen to an app and back, 25 times, while others try
  mkdir -p $T/f/data/app; cp $H $T/f/data/app/; local s=; for n in $(seq 25); do s+="app id.tinydroid.hello; until hello 9000; key 3; until home 9000; "; done
  touch $T/try; timeout 100 "$B" --sys $SYS --data $T/f --no-adb --log 5 --script "until home 9000; ${s}say over; wait 4000" > $O/changes.log 2>&1 & a=$!
  till 5 "grep -q Drawn $O/changes.log"; others 4 timeout 5 "$B" --sys $SYS --data $T/g --no-adb --serve 0
  till 90 "grep -q '^== over' $O/changes.log || ! kill -0 $a"; rm $T/try; wait $a; local r=$?; wait
  ok "fifty changes of the app" "[ $r = 0 ] && [ \$(grep -cE '^ *[0-9.]+ (Home|Open)' $O/changes.log) = 50 ]" $O/changes.log
  ok "and nobody got in between" "only3 20"
  # what scripts start
  for n in 1 2 3; do timeout 30 "$B" --sys $SYS --data $T/s$n --no-adb --log 5 --script "say in; wait 700; say out" >> $O/turns.log 2>&1 & done; wait
  ok "scripts take turns" "[ \"\$(sed -n 's/^== //p' $O/turns.log | paste -sd' ')\" = 'in out in out in out' ]" $O/turns.log
}

# two tabs, and one from an address without protection. The page asks the web server for a file as soon as it is the device: that shows who goes on, and when
t_web() {
  local c=${TINYDROID_BROWSER:-$(command -v chromium chromium-browser google-chrome-stable google-chrome microsoft-edge brave-browser | head -1)}; [ -n "$c" ] || { echo "no browser here: two tabs are not tried"; return; }
  ok "a second tab waits until the first one is closed" "timeout 40 python3 - '$c' $T > $O/web.log 2>&1" $O/web.log <<'END'
import http.server, socketserver, subprocess, sys, threading
c, t = sys.argv[1:]; seen, end = [], threading.Event()
PAGE = '''<!doctype html><script>
const wait = ms => new Promise(r => setTimeout(r, ms)), tab = u => { const f = document.createElement('iframe'); f.src = u; document.body.append(f); return f; }, says = f => f.contentDocument.getElementById('w1').textContent;
onload = async () => {
  tab('http://tinydroid.test:' + location.port + '/index.html'); const a = tab('index.html'); await wait(1500);
  const b = tab('index.html'); await wait(1500); await fetch('two' + (says(b) && says(b) !== says(a) ? '' : '-silent')); a.remove(); await wait(1500); await fetch('end');
};
</script><body>'''
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a): super().__init__(*a, directory='web/www')
    def do_GET(s):
        p = s.path.split('?')[0][1:]
        if p in ('x.pack', 'two', 'two-silent', 'end'): seen.append(p + ('' if '127.0.0.1' in s.headers['Host'] else ' without protection'))
        if p == 'end': end.set()
        b = {'': PAGE, 'packs.json': '{"apps": {}, "packs": [{"file": "x.pack", "size": 1}]}', 'two': '', 'two-silent': '', 'end': ''}.get(p)
        if b is None: return super().do_GET() if p in ('index.html', 'device.js') else s.send_error(404)
        s.send_response(200); s.send_header('Content-Type', 'text/html' if p == '' else 'application/json'); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b.encode())
    def log_message(s, *a): pass
class S(socketserver.ThreadingMixIn, http.server.HTTPServer): daemon_threads = True
w = S(('127.0.0.1', 0), H); threading.Thread(target=w.serve_forever, daemon=True).start()
p = subprocess.Popen([c, '--headless=new', '--no-sandbox', '--disable-gpu', '--no-first-run', f'--user-data-dir={t}/chrome', '--host-resolver-rules=MAP tinydroid.test 127.0.0.1', f'http://127.0.0.1:{w.server_port}/'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
end.wait(30); p.kill(); p.wait(); print(seen); sys.exit(seen != ['x.pack', 'two', 'x.pack', 'end'])
END
}

t_wine() {
  [ -f "$EXE" ] && [ -d "$WSYS/system" ] && command -v "$WINE" > /dev/null || { echo "no Windows program, no image for it or no Wine here: not tried under Wine"; return; }
  export DISPLAY=${DISPLAY:-:77} TINYDROID_GL=cpu ADB=${ADB:-$ALAT/platform-tools/adb}; [ -x "$ADB" ] || ADB=$(command -v adb)
  local a e p=$((20000 + RANDOM % 9000)) n r l c=${CHANGES:-12} EXE=$(realpath "$EXE") i=$T/more.apk; e="$T/something else.exe"; cp "$EXE" "$e"; cp $H $i
  # which program, which folder, which arguments: its code. Without --serve it has a window
  w() { local e=$1 d=$2; shift 2; EXE=$e T=${S:-100} bash tools/dev/win.sh $T/$d "$@"; }
  adb() { HOME=$T/adb ANDROID_ADB_SERVER_PORT=15048 timeout 20 $ADB "$@" 2> /dev/null; }; mkdir $T/adb
  # so many processes, one after the other, have begun with this folder (and this app)
  starts() { grep -ac "^---- .*$2" $T/$1/tinydroid.log 2> /dev/null; }
  app() { adb -s 127.0.0.1:$p shell pidof id.tinydroid.$1 | grep -q 4321; }
  mkdir -p $T/w/data/app $T/v/data/app; cp $H $T/w/data/app/hello.apk; cp $H $T/v/data/app/hello.apk
  w "$EXE" w --adb $p > $O/w.log 2>&1 & a=$!
  ok "Wine: a window comes" "till 60 '[ \"\$(starts w)\" = 1 ] && adb connect 127.0.0.1:$p | grep -q connected.to && app home'" $O/w.log
  # those without a window end with 3; those with one bring the one that is there to the front, and give it what they were to open
  l=(); r=(); w "$EXE" x1 --serve 0 > $O/x1.log 2>&1 & l+=($!); w "$e" x2 --serve 0 --from 1 --rose 000000010000000100000000000000000000000000000000 > $O/x2.log 2>&1 & l+=($!)
  w "$EXE" x3 > $O/x3.log 2>&1 & l+=($!); w "$e" x4 $i > $O/x4.log 2>&1 & l+=($!); for n in ${l[@]}; do wait $n; r+=($?); done
  ok "Wine: a second start (${r[*]})" "[ '${r[*]}' = '3 3 0 0' ] && [ -z \"\$(ls -d $T/x? 2> /dev/null)\" ]" $O/x1.log
  ok "Wine: what it was to open goes to the first one" "till 20 '[ -f $T/w/data/app/more.apk ]'" $T/w/tinydroid.log
  # changes of the app, while others try
  touch $T/try; : > $T/codes; l=(); S=20 others 3 w "$EXE" y --serve 0; r=$(starts w)
  for n in $(seq $c); do
    if [ $((n % 2)) = 1 ]; then e=hello; adb -s 127.0.0.1:$p shell am start -n id.tinydroid.hello/.MainActivity; else e=home; adb -s 127.0.0.1:$p shell am start -a android.intent.action.MAIN -c android.intent.category.HOME; fi > /dev/null
    till 20 "[ \$(starts w) -ge $((r + n)) ] && app $e" || break
  done
  rm $T/try; wait $(jobs -p | grep -v "^$a$")
  ok "Wine: $c changes of the app" "[ \$(starts w) = $((r + c)) ]" $T/w/tinydroid.log; ok "Wine: and nobody got in between ($(sort $T/codes | uniq -c | tr -s ' \n' ' '))" "only3 5"
  adb kill-server; pkill -9 -f "Z:$T/w( |\$)"; wait $a 2> /dev/null
  # an app that breaks: the next process has the claim from one that could not say anything any more
  w "$EXE" v --no-adb --open /data/app/hello.apk --prop debug.jatuh=alamat,3 > $O/v.log 2>&1 & a=$!
  ok "Wine: one that was killed makes room" "till 30 '[ \"\$(starts v)\" = 1 ]'" $O/v.log
  touch $T/try; : > $T/codes; S=20 others 2 w "$EXE" y --serve 0; ok "Wine: an app that breaks is there again" "till 40 '[ \"\$(starts v hello.apk)\" = 2 ]'" $T/v/tinydroid.log; sleep 3; rm $T/try
  wait $(jobs -p | grep -v "^$a$"); ok "Wine: and nobody got in between ($(sort $T/codes | uniq -c | tr -s ' \n' ' '))" "only3 2"
}

for n in "${@:-linux web wine}"; do for n in $n; do t_$n; done; done
echo "one: $N ok, $F failed"; [ $F = 0 ]
