# peramban.py <page> <seconds>: serves web/www and the page, opens it in the browser of this computer, prints what the test app says and ends with it
import http.server, shutil, socketserver, subprocess, sys, tempfile, threading
page, end, said = open(sys.argv[1]).read(), threading.Event(), []
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a): super().__init__(*a, directory='web/www')
    def do_GET(s):
        if s.path != '/': return super().do_GET()
        s.send_response(200); s.send_header('Content-Type', 'text/html'); s.send_header('Content-Length', str(len(page))); s.end_headers(); s.wfile.write(page.encode())
    def do_POST(s):
        t = s.rfile.read(int(s.headers['Content-Length'])).decode('utf-8', 'replace'); s.send_response(204); s.end_headers()
        for l in t.split('\n'): said.append(l); print('  ' + l[:260], flush=True) if len(said) < 6000 else None
        if 'Suite: done' in t or 'EVENT dead' in t or 'EVENT crash' in t: end.set()
    def log_message(s, *a): pass
class S(socketserver.ThreadingMixIn, http.server.HTTPServer): daemon_threads = True
w = S(('127.0.0.1', 0), H); threading.Thread(target=w.serve_forever, daemon=True).start(); d = tempfile.mkdtemp()
p = subprocess.Popen([shutil.which('google-chrome-stable') or shutil.which('google-chrome') or shutil.which('chromium'), '--headless=new', '--no-sandbox', '--disable-gpu', '--no-first-run', f'--user-data-dir={d}', f'http://127.0.0.1:{w.server_port}/'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
end.wait(float(sys.argv[2])); p.kill(); p.wait(); ok = sum(': ok (' in l for l in said); bad = sum(': FAILED' in l for l in said); print(f'BROWSER {ok} ok, {bad} failed, {"it got to the end" if end.is_set() else "it did not get to the end"}')
