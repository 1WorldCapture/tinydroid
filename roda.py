# roda.py <binary> <image> <app>: the wheel of a mouse over the first app of the home screen, at ten heights of its place, and small steps of something smooth: how often does the app open by that?
import os, shutil, socket, subprocess, sys, tempfile, time
sys.path.insert(0, 'tests'); from adb import Page
B, I, A = map(os.path.abspath, sys.argv[1:4])
def once(y, far, notch):
    d = tempfile.mkdtemp(); os.makedirs(f'{d}/data/app'); shutil.copy(A, f'{d}/data/app/both.apk')
    with socket.create_server(('127.0.0.1', 0)) as s: port = s.getsockname()[1]
    with open(f'{d}/log', 'w') as l: p = subprocess.Popen([B, '--sys', I, '--data', d, '--log', '4', '--locale', 'en-US', '--no-adb', '--no-stats', '--serve', str(port)], stdout=l, stderr=subprocess.STDOUT)
    log = lambda: open(f'{d}/log', errors='replace').read()
    for _ in range(100):
        try: g = Page(port); break
        except OSError: time.sleep(.1)
    end = time.time() + 20
    while 'tinydroid.home' not in log() and time.time() < end: time.sleep(.1)
    time.sleep(4)
    if far: g.say(f'w 108 {y} 0 {far} {notch}')
    else: g.say(f't 0 108 {y}'); g.say(f't 1 108 {y}')
    end = time.time() + 4
    while 'tv: page: ' not in log() and time.time() < end: time.sleep(.1)
    o = 'tv: page: ' in log(); p.terminate(); p.wait(); shutil.rmtree(d); return o
Y = range(634, 824, 20)
print('a tap opens it:', once(724, 0, 0), flush=True)
for what, far, notch in [('a notch up', 140, 1), ('a notch down', -140, 1), ('a small step up', 20, 0), ('a small step down', -20, 0)]:
    l = [once(y, far, notch) for y in Y]; print(f'{what}: opens it at {sum(l)} of {len(l)} heights', ''.join('.X'[o] for o in l), flush=True)
