#!/bin/bash
# stats.sh <tinydroid binary> <image>: statistics are sent only by a Tinydroid that has a key, only after it has said so, never when they are off, once a day, and they say nothing else than docs/privacy.md.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); N=0; F=0; P=$T/d/data/system/prefs
mkdir -p $T/d/data/app $T/p/src; : > $T/got
# the server has a certificate that only this image trusts
cp -al $I $T/i 2> /dev/null || { rm -rf $T/i; cp -a $I $T/i; }; openssl req -x509 -newkey rsa:2048 -nodes -keyout $T/key.pem -out $T/cert.pem -days 2 -subj /CN=stats.test -addext subjectAltName=IP:10.0.2.2 2> $T/openssl.log
cp $T/cert.pem $T/i/system/etc/security/cacerts/$(openssl x509 -in $T/cert.pem -noout -subject_hash_old).0; I=$T/i
python3 - $T > /dev/null 2> $T/server <<'S' &
import http.server, json, ssl, sys
T = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        m = json.loads(s.rfile.read(int(s.headers['Content-Length'])))
        with open(T + '/got', 'a') as f: f.write(json.dumps([s.path, dict(s.headers), m]) + '\n')
        a = json.dumps({'results': {m['batch'][0]['uuid']: {'result': 'ok'}}}).encode()
        s.send_response(int(open(T + '/say').read())); s.send_header('Content-Length', str(len(a))); s.end_headers(); s.wfile.write(a)
c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(T + '/cert.pem', T + '/key.pem')
h = http.server.HTTPServer(('127.0.0.1', 0), H); h.socket = c.wrap_socket(h.socket, server_side=True); open(T + '/port', 'w').write(str(h.server_port)); h.serve_forever()
S
W=$!; trap 'kill $W; [ $F = 0 ] && rm -r $T' EXIT; echo 200 > $T/say; until [ -s $T/port ]; do sleep 0.1; done; KEY="https://10.0.2.2:$(cat $T/port) phc_test"
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; tail -5 $T/log | cut -c1-200; tail -2 $T/got | cut -c1-600; fi; }
run() { $B --sys $I --data $T/d --net --log 4 "$@" > $T/log 2>&1; }
home() { run "${@:2}" --script "until tinydroid.home 20000; wait 2500; $1"; }
got() { wc -l < $T/got; }
SHUT="key 4; wait 500"; TALLY=$T/d/data/system/tally
# where the button of the notice is: 52 pixels above the lower edge of its white window
button() { python3 -I -c '
import struct, sys, zlib
d = open(sys.argv[1], "rb").read(); w, n = struct.unpack(">I", d[16:20])[0], struct.unpack(">I", d[33:37])[0]; p = zlib.decompress(d[41:41 + n]); most = run = end = 0
for y in range(len(p) // (w * 4 + 1)):
    o = y * (w * 4 + 1) + 1 + 645 * 4; run = run + 1 if p[o:o + 3] == b"\xff\xff\xff" else 0
    if run > most: most, end = run, y
print(end - 52)' $1; }
home "$SHUT"; ok "without a key nobody is told" "! grep -q ^stats $P 2> /dev/null"
export TINYDROID_STATS=$KEY
home "$SHUT" --no-stats; home "$SHUT" --no-telemetry; ok "nor with --no-stats or --no-telemetry" "! grep -q ^stats $P 2> /dev/null"
echo 9000 0 0 0 > $TALLY; home "shot ${SHOT:=$T/notice.png}; wait 1500"; ok "nothing is sent before somebody has closed it" "! grep -q ^stats $P 2> /dev/null && [ $(got) = 0 ]"; rm -f $TALLY
echo stats=0 >> $P; home "$SHUT"; ok "off stays off, also if it was an older version that asked" "grep -qx stats=0 $P && [ ! -e $TALLY ] && [ $(got) = 0 ]"
sed -i /^stats/d $P; home "$SHUT"; ok "whoever has closed it was told" "grep -qxE 'stats=[0-9a-f-]{36}' $P"
sed -i /^stats/d $P; home "tap 590 $(button $SHOT); wait 500"; ID=$(sed -n s/^stats=//p $P); ok "OK closes it, too" "[ ${#ID} = 36 ] && [ $(got) = 0 ]"
echo 'package org.example.crash; public class Layar extends android.app.Activity { protected void onCreate(android.os.Bundle b) { super.onCreate(b); throw new IllegalStateException("secret"); } }' > $T/p/src/Layar.java
echo '<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="org.example.crash" android:versionCode="1" android:versionName="1"><uses-sdk android:minSdkVersion="26" android:targetSdkVersion="30" /><application android:label="Crash"><activity android:name=".Layar"><intent-filter><action android:name="android.intent.action.MAIN" /><category android:name="android.intent.category.LAUNCHER" /></intent-filter></activity></application></manifest>' > $T/p/AndroidManifest.xml
bash tests/apk.sh $T/p $T/d/data/app/crash.apk > $T/apk.log 2>&1 || cat $T/apk.log
run --open /data/app/crash.apk --script "wait 1000"
echo 503 > $T/say; home "wait 1500"; ok "a server that is busy" "[ $(got) = 1 ] && ! grep -q ^stats-sent $P"
echo 200 > $T/say; home "wait 1500"; ok "one message" "[ $(got) = 2 ] && grep -q ^stats-sent $P"
home "wait 1500"; ok "and no other one on this day" "[ $(got) = 2 ]"
ok "it says what privacy.md says" "python3 - $T $ID $(sed -n 's/^version = "\(.*\)"/\1/p' host/Cargo.toml | head -1) <<'E'
import json, re, sys
path, head, m = json.loads(open(sys.argv[1] + '/got').read().splitlines()[1]); e, = m['batch']; p = e['properties']; h = {k.lower(): v for k, v in head.items()}
assert path == '/i/v1/analytics/events' and h['authorization'] == 'Bearer phc_test' and h['user-agent'] == h['posthog-sdk-info'] == 'tinydroid/' + sys.argv[3], h
assert set(h) <= {'authorization', 'content-type', 'user-agent', 'posthog-sdk-info', 'posthog-request-id', 'posthog-attempt', 'posthog-request-timestamp', 'host', 'connection', 'accept-encoding', 'content-length'}, h
assert set(m) == {'created_at', 'batch'} and set(e) == {'event', 'uuid', 'distinct_id', 'timestamp', 'options', 'properties'} and e['options'] == {'process_person_profile': False}, m
assert e['event'] == 'day' and e['distinct_id'] == sys.argv[2] and re.fullmatch('[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}', e['uuid']), e
assert set(p) - {'fps'} == {'version', 'system', 'ram_mb', 'crashes', '\$ip', '\$geoip_disable'} and p['version'] == sys.argv[3] and p['system'] == 'linux' and p['crashes'] == 1 and 5 < p['ram_mb'] < 500 and p['\$geoip_disable'] is True and p['\$ip'] == '0.0.0.0', p
E"
sed -i s/^stats-sent=.*/stats-sent=1/ $P; home "wait 1500" --no-stats; ok "--no-stats sends nothing" "[ $(got) = 2 ]"
home "wait 1500"; ok "the next day has a message, too" "[ $(got) = 3 ]"
echo "stats: $N ok, $F failed"; [ $F = 0 ]
