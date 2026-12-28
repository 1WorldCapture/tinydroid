#!/usr/bin/env python3
"""Build a Tinydroid system image from an AOSP 11 system tree.

  mkimage.py <sysroot> <out dir> --d8 path/to/d8.jar [--profile file] [--locales en,in] [--density 320] [--width 480] [--certs folder]
  mkimage.py --certs <image> [folder]      only add the root certificates that are missing to an image

What it does, and why it makes the system small:
  * the platform code of 20 files becomes one set of DEX files, and within
    each the strings and the code that starts need sit next to each other
    (arrange.py). With --profile, a file that the script command `profile`
    of a development build has written, so do the classes that ran
  * framework resources keep only the wanted languages and densities
  * locale data (ICU) keeps only the wanted languages
  * fonts are reduced to the ones listed below
Nothing is rewritten: every byte of code comes from the AOSP build. The
sysroot comes from tools/dev/sysroot.py. NOTICE.txt in the image has the
licences of what is in it.
"""
import sys, os, struct, zipfile, subprocess, shutil, re, zlib, base64, hashlib, gzip, html

JARS = ["apex/com.android.art/javalib/" + j for j in ("core-oj.jar", "core-libart.jar", "core-icu4j.jar", "okhttp.jar", "bouncycastle.jar", "apache-xml.jar")] + \
       ["system/framework/" + j for j in ("ext.jar", "framework.jar", "telephony-common.jar", "voip-common.jar", "ims-common.jar", "framework-atb-backward-compatibility.jar")] + \
       ["apex/com.android.conscrypt/javalib/conscrypt.jar", "apex/com.android.media/javalib/updatable-media.jar", "apex/com.android.mediaprovider/javalib/framework-mediaprovider.jar",
        "apex/com.android.os.statsd/javalib/framework-statsd.jar", "apex/com.android.permission/javalib/framework-permission.jar", "apex/com.android.sdkext/javalib/framework-sdkextensions.jar",
        "apex/com.android.wifi/javalib/framework-wifi.jar", "apex/com.android.tethering/javalib/framework-tethering.jar"]
FONTS = ["Roboto-%s.ttf" % s for s in ("Regular", "Bold", "Medium", "Light", "Thin", "Black", "Italic", "BoldItalic", "MediumItalic", "LightItalic", "ThinItalic", "BlackItalic")] + \
        ["DroidSansMono.ttf", "NotoSansSymbols-Regular-Subsetted.ttf", "NotoSerif-Regular.ttf", "NotoSerif-Bold.ttf", "NotoSerif-Italic.ttf", "NotoSerif-BoldItalic.ttf"]

SONAMES = [(b'libssl.so', b'libss1.so'), (b'libcrypto.so', b'libcrypt0.so')]

u16 = lambda d, o: struct.unpack_from('<H', d, o)[0]
u32 = lambda d, o: struct.unpack_from('<I', d, o)[0]

class Pool:
    """A resource string pool that can be cut down to the strings in use."""
    def __init__(s, d, o):
        s.hdr, s.size = u16(d, o + 2), u32(d, o + 4)
        s.n, s.ns, s.flags, strs, styles = struct.unpack_from('<5I', d, o + 8)
        s.d = d[o:o + s.size]
        s.utf8 = s.flags & 0x100
        s.raw = []
        for i in range(s.n):
            p = strs + u32(s.d, s.hdr + i * 4); q = p
            if s.utf8:
                if s.d[q] & 0x80: q += 1
                q += 1; k = s.d[q]; q += 1
                if k & 0x80: k = (k & 0x7f) << 8 | s.d[q]; q += 1
                s.raw.append(s.d[p:q + k + 1])
            else:
                k = u16(s.d, q); q += 2
                if k & 0x8000: k = (k & 0x7fff) << 16 | u16(s.d, q); q += 2
                s.raw.append(s.d[p:q + k * 2 + 2])
        s.sp = []
        for i in range(s.ns):
            p = styles + u32(s.d, s.hdr + (s.n + i) * 4); v = []
            while u32(s.d, p) != 0xffffffff: v.append(struct.unpack_from('<3I', s.d, p)); p += 12
            s.sp.append(v)
    def text(s, i):
        r = s.raw[i]
        if s.utf8:
            q = 1 + (r[0] >> 7); k = r[q]; q += 1
            if k & 0x80: k = (k & 0x7f) << 8 | r[q]; q += 1
            return r[q:q + k].decode('utf8', 'replace')
        q = 4 if u16(r, 0) & 0x8000 else 2
        return r[q:-2].decode('utf-16le', 'replace')
    def cut(s, used):
        """Keep `used`; returns (bytes, old index -> new index)."""
        used = set(used)
        while True:
            more = {sp[0] for i in used if i < s.ns for sp in s.sp[i]} - used
            if not more: break
            used |= more
        order = sorted(i for i in used if i < s.ns) + sorted(i for i in used if i >= s.ns)
        m = {o: n for n, o in enumerate(order)}
        ns = sum(1 for i in order if i < s.ns)
        body = b''; off = []
        parts = []; at = 0
        for i in order: off.append(at); parts.append(s.raw[i]); at += len(s.raw[i])
        body = b''.join(parts); body += b'\0' * (-len(body) % 4)
        st = b''; soff = []
        for i in order[:ns]:
            soff.append(len(st))
            for sp in s.sp[i]: st += struct.pack('<3I', m[sp[0]], sp[1], sp[2])
            st += b'\xff\xff\xff\xff'
        if ns: st += b'\xff' * 8
        h = 28; strs = h + 4 * (len(order) + ns)
        out = struct.pack('<HHIIIIII', 1, h, strs + len(body) + len(st), len(order), ns, s.flags & ~1, strs, strs + len(body) if ns else 0)
        return out + struct.pack('<%dI' % len(off), *off) + struct.pack('<%dI' % len(soff), *soff) + body + st, m

def prune_arsc(d, locales, density, width):
    size = u32(d, 4); npk = u32(d, 8)
    pool = Pool(d, 12); o = 12 + pool.size
    used = set(); pk = []
    def entries(c):
        """offsets of the entries in a type chunk"""
        fl, n, start, hs = d[c + 9], u32(d, c + 12), u32(d, c + 16), u16(d, c + 2)
        for e in range(n):
            if fl & 1: yield c + start + u16(d, c + hs + e * 4 + 2) * 4
            elif fl & 2:
                v = u16(d, c + hs + e * 2)
                if v != 0xffff: yield c + start + v * 4
            else:
                v = u32(d, c + hs + e * 4)
                if v != 0xffffffff: yield c + start + v
    def values(c):
        for e in entries(c):
            if u16(d, e + 2) & 1:
                n = u32(d, e + 12); p = e + u16(d, e)
                for _ in range(n): yield p + 4; p += 12
            else: yield e + u16(d, e)
    def cfg(c):
        b = d[c + 20:c + 20 + 64]
        return dict(mcc=u16(b, 4), mnc=u16(b, 6), lang=b[8:10], country=b[10:12], density=u16(b, 14), sdk=u16(b, 24), sw=u16(b, 30), rest=bytes(b[:14]) + bytes(b[16:]))
    dropped = kept = 0
    for _ in range(npk):
        psz, hs = u32(d, o + 4), u16(d, o + 2)
        chunks = []; p = o + hs
        while p < o + psz:
            t, cs = u16(d, p), u32(d, p + 4); chunks.append((t, p, cs)); p += cs
        # for a density family (same type and otherwise same configuration) keep the best match
        fam = {}
        for t, p, cs in chunks:
            if t == 0x201:
                k = cfg(p)
                if k['density'] not in (0, 0xffff, 0xfffe): fam.setdefault((d[p + 8], k['rest']), []).append(k['density'])
        keep = []
        for t, p, cs in chunks:
            if t == 0x201:
                k = cfg(p); l = k['lang'].rstrip(b'\0').decode('latin1')
                ok = k['mcc'] == 0 and (l == '' or l in locales) and not (l and k['country'].strip(b'\0') and k['country'] not in (b'US',))
                if k['sw'] > width: ok = False
                if ok and k['density'] not in (0, 0xffff, 0xfffe):
                    ds = fam[(d[p + 8], k['rest'])]
                    ok = k['density'] == density or density not in ds and k['density'] == min(ds, key=lambda x: (x < density, abs(x - density)))
                if not ok: dropped += 1; continue
                kept += 1
                for v in values(p):
                    if d[v + 3] == 3: used.add(u32(d, v + 4))
            keep.append((t, p, cs))
        pk.append((o, hs, keep)); o += psz
    new, m = pool.cut(used)
    d = bytearray(d); files = {pool.text(i) for i in used}
    out = b''
    for o, hs, keep in pk:
        body = b''
        for t, p, cs in keep:
            if t == 0x201:
                for v in values(p):
                    if d[v + 3] == 3: struct.pack_into('<I', d, v + 4, m[u32(d, v + 4)])
            body += bytes(d[p:p + cs])
        h = bytearray(d[o:o + hs]); struct.pack_into('<I', h, 4, hs + len(body)); out += bytes(h) + body
    r = struct.pack('<HHII', 2, 12, 12 + len(new) + len(out), npk) + new + out
    print(f'  resources.arsc: {size >> 10} KiB -> {len(r) >> 10} KiB, {kept} type chunks kept, {dropped} dropped, {pool.n} -> {len(m)} strings')
    return r, files

def prune_apk(src, dst, locales, density, width):
    z = zipfile.ZipFile(src)
    a, files = prune_arsc(z.read('resources.arsc'), locales, density, width)
    with open(dst, 'wb') as f, zipfile.ZipFile(f, 'w') as o:
        def put(n, b, stored):
            i = zipfile.ZipInfo(n, (2009, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_STORED if stored else zipfile.ZIP_DEFLATED
            if stored: i.extra = b'\0' * ((-(f.tell() + 30 + len(n))) % 4)
            o.writestr(i, b)
        n = 0
        for i in z.infolist():
            if i.filename == 'resources.arsc': continue
            if i.filename.startswith('res/') and i.filename not in files: continue
            if i.filename.startswith('META-INF/'): continue
            put(i.filename, z.read(i.filename), i.compress_type == 0 and i.filename.endswith(('.png', '.jpg', '.ogg', '.webp'))); n += 1
        put('resources.arsc', a, True)
    print(f'  {os.path.basename(dst)}: {os.path.getsize(src) >> 10} KiB -> {os.path.getsize(dst) >> 10} KiB, {n + 1} of {len(z.infolist())} files')

def prune_icu(src, dst, locales):
    d = open(src, 'rb').read()
    hs = u16(d, 0); n = u32(d, hs)
    ent = [(u32(d, hs + 4 + i * 8), u32(d, hs + 8 + i * 8)) for i in range(n)]
    def name(o): e = d.index(0, hs + o); return d[hs + o:e].decode()
    items = [(name(a), hs + b) for a, b in ent]
    ends = [items[i + 1][1] if i + 1 < n else len(d) for i in range(n)]
    want = set(locales) | {'id', 'root', 'res_index', 'pool', 'supplementalData', 'en', 'en_US', 'en_US_POSIX', 'en_001', 'id_ID', 'in', 'in_ID'}
    keep = []
    for (nm, o), e in zip(items, ends):
        p = nm.split('/', 1)[1]; b = p.split('/')[-1]
        # what is in translit/ comes from java/icu (tools/dev/java.sh), so that older images get it, too
        if p.startswith('translit/') or p.startswith('rbnf/') and b[:-4] not in want: continue
        if p.startswith('coll/') and b[:-4] not in want and b != 'ucadata.icu': continue
        if b.endswith('.res'):
            s = b[:-4]
            if re.fullmatch(r'[a-z]{2,3}(_[A-Za-z0-9]+)*', s) and s not in want: continue
        if b.endswith('.cnv') or b.endswith('.dict') or b in ('cns-11643-1992.cnv',): continue
        keep.append((nm, d[o:e]))
    names = b''.join(k.encode() + b'\0' for k, _ in keep)
    toc = 4 + 8 * len(keep); base = toc + len(names); base += -(hs + base) % 16
    t = struct.pack('<I', len(keep)); no = toc; do = base; blob = b''
    for k, b in keep:
        t += struct.pack('<II', no, do + len(blob)); no += len(k) + 1; blob += b + b'\0' * (-len(b) % 16)
    out = d[:hs] + t + names; out += b'\0' * (hs + base - len(out)) + blob
    open(dst, 'wb').write(out)
    print(f'  icu data: {len(d) >> 10} KiB -> {len(out) >> 10} KiB, {len(keep)} of {n} items')

def der(d, o):
    """Kind, start and end of the DER value at o"""
    n = d[o + 1]; p = o + 2
    if n & 128: k = n & 127; n = int.from_bytes(d[p:p + k], 'big'); p += k
    return d[o], p, p + n
def add_certs(store, mozilla):
    """The image is of 2020. Add the root certificates that are trusted today and not in it; none of the old ones goes.
    They are Mozilla's list as the package ca-certificates of Debian and Ubuntu has it (MPL 2.0), from its own folder:
    what an administrator has added to this computer lies elsewhere and does not get in."""
    if not os.path.isdir(mozilla): print(f'  no root certificates in {mozilla}: the package ca-certificates is missing'); return
    def load(f):
        m = re.search(rb'-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----', open(f, 'rb').read(), re.S)
        return base64.b64decode(m[1]) if m else None
    have = {load(os.path.join(store, f)) for f in os.listdir(store)}; n = 0
    for f in sorted(os.listdir(mozilla)):
        c = load(os.path.join(mozilla, f)) if f.endswith('.crt') else None
        if c is None or c in have: continue
        # the name of the file is what the system looks for: a hash of the subject, as OpenSSL made it once
        _, o, _ = der(c, 0); _, o, _ = der(c, o)
        k, _, e = der(c, o)
        if k == 0xa0: o = e
        for _ in range(4): o = der(c, o)[2]
        h = '%08x' % u32(hashlib.md5(c[o:der(c, o)[2]]).digest(), 0); i = 0
        while os.path.exists(os.path.join(store, f'{h}.{i}')): i += 1
        b = base64.b64encode(c).decode()
        open(os.path.join(store, f'{h}.{i}'), 'w').write('-----BEGIN CERTIFICATE-----\n' + '\n'.join(b[x:x + 64] for x in range(0, len(b), 64)) + '\n-----END CERTIFICATE-----\n')
        have.add(c); n += 1
    print(f'  {n} root certificates added, {len(os.listdir(store))} in all')
MOZILLA = '/usr/share/ca-certificates/mozilla'

def notices(S, out):
    """What the authors of the system want to be told to whoever gets it: those parts of Google's list that speak of something in this image, and the lists of modules that are not in it"""
    line = lambda c: '\n' + c * 60 + '\n'; r = []; n = 0
    # (many classes come from modules and JAR files that are not there themselves any more)
    left = set(os.listdir(os.path.join(out, 'apex'))) | {j.split('/')[1] for j in JARS if j.startswith('apex/')}; listed = set()
    def here(f):
        m = re.fullmatch(r'/system/apex/(com\.android\.[a-z.]+?)(\.debug|\.release)?\.apex', f)
        if m: listed.add(m[1]); return m[1] in left
        return f[1:] in JARS or os.path.lexists(os.path.join(out, f[1:].replace('/bootstrap/', '/')))
    p = os.path.join(S, 'NOTICE.txt')
    for x in open(p, encoding='utf-8', errors='replace').read().split(line('=') + 'Notices for file(s):\n')[1:] if os.path.exists(p) else []:
        files, _, text = x.partition(line('-')); files = [f for f in files.split('\n') if here(f)]
        if files: r.append('\n'.join(files) + line('-') + text.strip('\n')); n += 1
    for m in sorted(left - listed):
        p = os.path.join(S, 'apex', m, 'NOTICE.html.gz')
        if not os.path.exists(p): continue
        t = gzip.open(p, 'rt', encoding='utf-8', errors='replace').read(); n += 1
        t = re.sub(r'<style.*?</style>|<script.*?</script>', '', t, flags=re.S); t = html.unescape(re.sub(r'<[^>]*>', '', re.sub(r'<br ?/?>|</(div|tr|li|a)>', '\n', t)))
        r.append(f'the module {m}' + line('-') + re.sub(r'\n\s*\n\s*\n+', '\n\n', t).strip('\n'))
    if not n: print('  no notices in the sysroot'); return
    open(os.path.join(out, 'NOTICE.txt'), 'w', encoding='utf-8').write('Notices for the parts of Android in this folder' + line('=') + line('=').join(r) + '\n')
    print(f'  {n} notices, {os.path.getsize(os.path.join(out, "NOTICE.txt")) >> 10} KiB')

def main():
    a = sys.argv[1:]; opt = {}
    if a[:1] == ['--certs']: return add_certs(os.path.join(a[1], 'system/etc/security/cacerts'), a[2] if len(a) > 2 else MOZILLA)
    pos = []
    while a:
        x = a.pop(0)
        if x.startswith('--'): opt[x[2:]] = a.pop(0)
        else: pos.append(x)
    if len(pos) != 2 or 'd8' not in opt: sys.exit(__doc__)
    S, out = pos
    loc = opt.get('locales', 'en,in').split(','); den = int(opt.get('density', 320)); wid = int(opt.get('width', 480))
    P = lambda *p: os.path.join(out, *p)
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(P('system/framework')); os.makedirs(P('system/fonts')); os.makedirs(P('system/etc'))
    print('platform code'); env = {k: v for k, v in os.environ.items() if not k.endswith('JAVA_OPTIONS') and k != 'JAVA_TOOL_OPTIONS'}
    r = subprocess.run(['java', '-Xmx5g', '-cp', opt['d8'], 'com.android.tools.r8.D8', '--release', '--min-api', '30', '--android-platform-build', '--no-desugaring', *(['--startup-profile', opt['profile']] if 'profile' in opt else []), '--output', P('system/framework')] + [os.path.join(S, j) for j in JARS], capture_output=True, text=True, env=env)
    if r.returncode: sys.exit(r.stderr)
    print('  ' + ', '.join(f'{f} {os.path.getsize(P("system/framework", f)) >> 10} KiB' for f in sorted(os.listdir(P('system/framework')))))
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'arrange.py'), out], check=True)
    # everything in the jars that is not code
    with zipfile.ZipFile(P('system/framework/framework.jar'), 'w', zipfile.ZIP_DEFLATED) as o:
        seen = set()
        for j in JARS:
            z = zipfile.ZipFile(os.path.join(S, j))
            for i in z.infolist():
                n = i.filename
                if n.endswith('.dex') or n.endswith('/') or n.startswith('META-INF/MANIFEST') or '/geocoding/' in n or n in seen: continue
                seen.add(n); o.writestr(zipfile.ZipInfo(n, (2009, 1, 1, 0, 0, 0)), z.read(n), zipfile.ZIP_DEFLATED)
        print(f'  {len(seen)} resources of the class path')
    print('resources'); prune_apk(os.path.join(S, 'system/framework/framework-res.apk'), P('system/framework/framework-res.apk'), loc, den, wid)
    icu = 'apex/com.android.i18n/etc/icu'
    f = next((os.path.join(r, x) for r, _, fs in os.walk(os.path.join(S, 'apex')) for x in fs if x.startswith('icudt') and x.endswith('.dat')), None)
    rel = os.path.relpath(f, S); os.makedirs(os.path.dirname(P(rel)), exist_ok=True); prune_icu(f, P(rel), loc)
    print('fonts'); x = open(os.path.join(S, 'system/etc/fonts.xml')).read()
    def fam(m):
        b = m.group(0)
        b = re.sub(r'\s*<font [^>]*>\s*(\S+\.(?:ttf|otf|ttc))\b.*?</font>', lambda f: f.group(0) if f.group(1) in FONTS else '', b, flags=re.S)
        return b if '<font ' in b else ''
    x = re.sub(r'<!--.*?-->', '', x, flags=re.S); x = re.sub(r'<family\b.*?</family>', fam, x, flags=re.S)
    names = set(re.findall(r'<family[^>]* name="([^"]+)"', x)); x = re.sub(r'\s*<alias [^>]*to="([^"]+)"[^>]*/>', lambda m: m.group(0) if m.group(1) in names else '', x)
    open(P('system/etc/fonts.xml'), 'w').write(re.sub(r'\n\s*\n+', '\n', x))
    for f in FONTS: shutil.copy(os.path.join(S, 'system/fonts', f), P('system/fonts', f))
    print('  %d fonts, %d KiB' % (len(FONTS), sum(os.path.getsize(P('system/fonts', f)) for f in FONTS) >> 10))
    # small things apps look at, code that was part of the platform once, time zones, trust store and the native C library
    for rel in ('system/build.prop', 'system/framework/org.apache.http.legacy.jar'): shutil.copy(os.path.join(S, rel), P(rel))
    for d in ('apex/com.android.tzdata/etc', 'apex/com.android.conscrypt/cacerts', 'system/etc/security', 'system/usr/share/zoneinfo', 'apex/com.android.runtime/bin', 'apex/com.android.runtime/lib64/bionic'):
        s = os.path.join(S, d)
        if os.path.isdir(s): shutil.copytree(s, P(d), symlinks=True, dirs_exist_ok=True)
    add_certs(P('system/etc/security/cacerts'), opt.get('certs', MOZILLA))
    for f in ('libc.so', 'libm.so', 'libdl.so', 'libdl_android.so', 'libstdc++.so', 'libz.so', 'liblog.so', 'libandroid.so', 'libEGL.so', 'libGLESv1_CM.so', 'libGLESv2.so', 'libGLESv3.so', 'libOpenSLES.so', 'libOpenMAXAL.so', 'libaaudio.so', 'libmediandk.so', 'libjnigraphics.so', 'libvulkan.so', 'libnativewindow.so', 'libcamera2ndk.so', 'libsync.so', 'libbinder_ndk.so', 'libc++.so'):
        s = os.path.join(S, 'system/lib64', f); os.makedirs(P('system/lib64'), exist_ok=True)
        if os.path.lexists(s): shutil.copy(s, P('system/lib64', f), follow_symlinks=False)
    # TLS and certificates; other names, because apps bring a libcrypto.so and libssl.so of their own
    c = 'apex/com.android.conscrypt/lib64'; os.makedirs(P(c), exist_ok=True)
    for f in ('libjavacrypto.so', 'libssl.so', 'libcrypto.so'):
        b = open(os.path.join(S, c, f), 'rb').read()
        for x, y in SONAMES: b = b.replace(b'\0' + x + b'\0', b'\0' + y + b'\0')
        open(P(c, dict(SONAMES).get(f.encode(), f.encode()).decode()), 'wb').write(b)
    os.makedirs(P('system/bin'), exist_ok=True); s = os.path.join(S, 'system/bin/linker64')
    if os.path.lexists(s): shutil.copy(s, P('system/bin/linker64'), follow_symlinks=False)
    # everybody may read it (on a phone some files are for root alone), and links inside the image stay inside, wherever it is unpacked
    for r, ds, fs in os.walk(out):
        for f in ds + fs:
            l = os.path.join(r, f)
            if not os.path.islink(l): os.chmod(l, os.stat(l).st_mode | (0o755 if f in ds else 0o644))
            elif os.readlink(l).startswith('/'):
                t = os.path.relpath(os.path.join(out, os.readlink(l)[1:]), r); os.remove(l); os.symlink(t, l)
    print('licences'); notices(S, out)
    tot = sum(os.path.getsize(os.path.join(r, f)) for r, _, fs in os.walk(out) for f in fs if not os.path.islink(os.path.join(r, f)))
    print(f'image: {tot >> 20} MiB in {out}')
main()
