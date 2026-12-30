# mac.py <what> <words>: the test app on this Mac, only the tests with these words in their names
import os, shutil, subprocess, sys, tempfile
d = tempfile.mkdtemp(); e = dict(os.environ, TINYDROID_GL='cpu')
try: r = subprocess.run(['target/quick/tinydroid', 'target/suite.apk', '--sys', 'image', '--data', d + '/root', '--no-adb', '--locale', 'en-US', '--log', '4', '--prop', 'debug.only=' + sys.argv[2], '--script', 'suite 120000; mem'], env=e, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=170).stdout.decode('utf-8', 'replace')
except subprocess.TimeoutExpired as x: r = (x.stdout or b'').decode('utf-8', 'replace') + '\n(it took too long)'
l = [x for x in r.split('\n') if 'Suite: ' in x or 'panick' in x or 'Crash' in x or 'JNI' in x or 'Caused' in x or 'mem :' in x or 'too long' in x]
print('\n'.join('  ' + x[:260] for x in l) or r[-1500:]); print(f'MAC {sys.argv[1]} on {os.uname().machine}: {sum(": ok (" in x for x in l)} ok, {sum(": FAILED" in x for x in l)} failed, {"it got to the end" if "Suite: done" in r else "it did not get to the end"}'); shutil.rmtree(d, True)
