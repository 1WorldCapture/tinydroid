package id.tinydroid.suite;

import android.os.Binder;
import android.os.Bundle;
import android.os.Parcel;
import android.os.ParcelFileDescriptor;
import java.io.*;
import java.net.*;
import java.util.*;
import java.util.concurrent.TimeUnit;
import org.xml.sax.*;
import org.xml.sax.ext.DefaultHandler2;

/** Smaller parts that apps stumble over when they are missing. */
class Lain {
    static void eq(Object a, Object b) { Suite.eq(a, b); }
    static void eq(String[] a, Object none, String... b) { Suite.eq(Arrays.toString(a), Arrays.toString(b)); }
    /** Runs a program: exit code, output, complaints */
    static String[] run(String... a) throws Exception { Process p = Runtime.getRuntime().exec(a); p.getOutputStream().close(); String o = new String(Suite.all(p.getInputStream())), e = new String(Suite.all(p.getErrorStream())); return new String[] { "" + p.waitFor(), o, e }; }
    /** Two that take the same intent, and say who they are */
    public static class Satu extends android.app.Activity { int me() { return 11; } @Override protected void onCreate(android.os.Bundle b) { super.onCreate(b); setResult(me() + getIntent().getIntExtra("n", 0)); finish(); } }
    public static class Dua extends Satu { @Override int me() { return 12; } }
    static void all(Suite s) {
        s.test("method handles", () -> { java.lang.reflect.Constructor<?> c = Class.forName("id.tinydroid.suite.Gagang").getDeclaredConstructor(); c.setAccessible(true); ((Runnable) c.newInstance()).run(); });
        s.test("mail, clock and calendar", () -> {
            // every phone has an app for these, and many an app falls if nobody takes them: a link to a mail address in Compose does
            for (android.content.Intent i : new android.content.Intent[] { new android.content.Intent("android.intent.action.VIEW", android.net.Uri.parse("mailto:a@contoh.test")), new android.content.Intent("android.intent.action.SENDTO", android.net.Uri.parse("mailto:")), new android.content.Intent(android.provider.AlarmClock.ACTION_SET_TIMER), new android.content.Intent("android.intent.action.INSERT", android.provider.CalendarContract.Events.CONTENT_URI) }) s.startActivity(i);
            try { s.startActivity(new android.content.Intent("com.contoh.TIDAK_ADA")); Suite.eq(1, 2); } catch (android.content.ActivityNotFoundException e) { }
        });
        s.test("who has signed the platform", () -> {
            android.content.pm.PackageManager p = s.getPackageManager();
            for (android.content.pm.Signature x : p.getPackageInfo("android", android.content.pm.PackageManager.GET_SIGNING_CERTIFICATES).signingInfo.getApkContentsSigners()) Suite.cert(x.toByteArray()).verify(Suite.cert(x.toByteArray()).getPublicKey());
            // a permission that nobody has made is a sign that some app is not there
            Suite.eq(p.getPermissionInfo("android.permission.CAMERA", 0).packageName, "android");
            for (String n : new String[] { "com.contoh.lain.IZIN", "android.permission.POST_NOTIFICATIONS" }) try { p.getPermissionInfo(n, 0); throw new AssertionError(n); } catch (android.content.pm.PackageManager.NameNotFoundException e) { }
        });
        s.test("which of two activities", () -> {
            android.content.pm.PackageManager p = s.getPackageManager(); android.content.Intent i = new android.content.Intent("id.tinydroid.suite.PILIH").putExtra("n", 100), one = new android.content.Intent("id.tinydroid.suite.PASTI").putExtra("n", 100);
            eq(p.queryIntentActivities(i, 0).size(), 2); eq(p.resolveActivity(i, 0).activityInfo.packageName, "android"); eq(one.resolveActivity(p).getClassName(), Dua.class.getName());
            // one comes first
            Buku.Minta.got.clear(); s.startActivity(new android.content.Intent(s, Buku.Minta.class).putExtra("i", one)); eq(Buku.Minta.got.poll(8, java.util.concurrent.TimeUnit.SECONDS), "9 112"); Buku.until(s, s::hasWindowFocus);
            // both are as good: somebody has to say so, and whoever has asked hears from the one that was chosen
            s.startActivity(new android.content.Intent(s, Buku.Minta.class).putExtra("i", i)); Touch.tap(s, "Yang dua"); eq(Buku.Minta.got.poll(8, java.util.concurrent.TimeUnit.SECONDS), "9 112"); Buku.until(s, s::hasWindowFocus);
            s.startActivity(new android.content.Intent(s, Buku.Minta.class).putExtra("i", i)); Touch.tap(s, "Yang satu"); eq(Buku.Minta.got.poll(8, java.util.concurrent.TimeUnit.SECONDS), "9 111"); Buku.until(s, s::hasWindowFocus);
            // or nobody
            s.startActivity(new android.content.Intent(s, Buku.Minta.class).putExtra("i", i)); Buku.until(s, () -> Touch.windows().stream().anyMatch(v -> v.hasWindowFocus() && v.getContext().getPackageName().equals("android") || v.hasWindowFocus() && String.valueOf(v.getContext()).contains("Share"))); new android.app.Instrumentation().sendKeyDownUpSync(android.view.KeyEvent.KEYCODE_BACK); eq(Buku.Minta.got.poll(8, java.util.concurrent.TimeUnit.SECONDS), "9 0"); Buku.until(s, s::hasWindowFocus);
        });
        s.test("exec", () -> {
            eq(run("getprop", "ro.build.version.sdk")[1], "30\n"); eq(run("/system/bin/sh", "-c", "echo a b; echo c >&2; exit 3"), null, "3", "a b\n", "c\n");
            for (String[] c : new String[][] { { "su" }, { "/system/xbin/su", "-c", "id" }, { "tidak-ada" }, { "/system/bin/tidak-ada" } }) try { run(c); eq(1, 2); } catch (IOException e) { eq(e.getMessage().contains("error=2, No such file or directory"), true); }
            eq(run("which", "su"), null, "1", "", ""); eq(run("id", "-u")[1], android.os.Process.myUid() + "\n");
            // both ways at once, more than a pipe holds
            byte[] d = new byte[300_000]; new Random(9).nextBytes(d); Process p = new ProcessBuilder("cat").start(); Thread t = new Thread(() -> { try (OutputStream o = p.getOutputStream()) { o.write(d); } catch (IOException e) { } }); t.start(); eq(Arrays.equals(Suite.all(p.getInputStream()), d), true); eq(p.waitFor(), 0);
            // on the main thread, waiting for something that asks the package manager
            String[] r = { null }; java.util.concurrent.CountDownLatch l = new java.util.concurrent.CountDownLatch(1); s.runOnUiThread(() -> { try { r[0] = run("pm", "path", s.getPackageName())[1]; } catch (Exception e) { r[0] = "" + e; } l.countDown(); }); eq(l.await(5, TimeUnit.SECONDS), true); eq(r[0], "package:" + s.getPackageCodePath() + "\n");
            ProcessBuilder b = new ProcessBuilder("sh", "-c", "echo $SATU; pwd; ls nihil"); b.environment().put("SATU", "dua tiga"); b.directory(s.getCacheDir()).redirectErrorStream(true); Process q = b.start(); eq(new String(Suite.all(q.getInputStream())).startsWith("dua tiga\n" + s.getCacheDir().getPath() + "\nls: nihil"), true); eq(q.waitFor(), 1);
            Process z = new ProcessBuilder("sleep", "100").start(); try { z.exitValue(); eq(1, 2); } catch (IllegalThreadStateException e) { } eq(z.waitFor(20, TimeUnit.MILLISECONDS), false); z.destroy(); eq(z.waitFor(), 143); eq(z.isAlive(), false);
            File f = new File(s.getCacheDir(), "x.sh"); Suite.write(f, "#!/system/bin/sh\necho skrip $1\n"); eq(run(f.getPath(), "satu")[1], "skrip satu\n"); File g = new File(s.getCacheDir(), "out"); eq(new ProcessBuilder("echo", "ke berkas").redirectOutput(g).start().waitFor(), 0); eq(new String(java.nio.file.Files.readAllBytes(g.toPath())), "ke berkas\n");
            // the end of such a program closes nothing of ours: neither its file a second time nor whatever has got the number since
            for (int i = 0; i < 20; i++) { Process y = new ProcessBuilder("echo", "" + i).redirectOutput(g).start(); eq(y.getInputStream().read(), -1); try (java.io.FileInputStream h = new java.io.FileInputStream(f)) { eq(y.waitFor(), 0); Thread.sleep(5); eq(h.read(), (int) '#'); } } f.delete(); g.delete();
            eq(run("pm", "grant", s.getPackageName(), "android.permission.BODY_SENSORS")[0], "255"); eq(run("settings", "get", "global", "device_provisioned")[1], "1\n");
        });
        s.test("providers of security", () -> {
            // made only when somebody asks, and still in the order of a phone: the rules of the app come first
            java.security.Provider[] l = java.security.Security.getProviders(); String o = ""; for (java.security.Provider p : l) o += p.getName() + " ";
            eq(o, "AndroidNSSP AndroidOpenSSL CertPathProvider AndroidKeyStoreBCWorkaround BC HarmonyJSSE AndroidKeyStore ");
            eq(java.security.MessageDigest.getInstance("SHA-256").getProvider().getName(), "AndroidOpenSSL"); eq(javax.net.ssl.TrustManagerFactory.getInstance("PKIX").getProvider().getName(), "AndroidNSSP");
            java.security.Provider mine = new java.security.Provider("Suite", 1, "") { }; eq(java.security.Security.insertProviderAt(mine, 1), 1); eq(java.security.Security.getProviders()[1].getName(), "AndroidNSSP");
            java.security.Security.removeProvider("Suite"); eq(java.security.Security.getProviders().length, l.length); eq(java.security.Security.getProvider("AndroidNSSP").getName(), "AndroidNSSP");
        });
        // the table of these grows several times, and beyond 65536 places; some go, and others take their places
        s.test("interned strings", () -> {
            String[] keep = new String[52_000]; for (int i = 0; i < keep.length; i++) { keep[i] = ("kata" + i * 7).intern(); if (i % 3 == 0) ("gone" + i).intern(); }
            System.gc(); for (int i = 0; i < 9000; i++) ("later" + i).intern(); System.gc();
            for (int i = 0; i < keep.length; i++) { String o = new String("kata" + i * 7); if (o.intern() != keep[i] || o == keep[i]) throw new AssertionError(i + " is another one"); }
            eq(new String("onDestroy").intern() == "onDestroy", true); long n = System.nanoTime(); String u = "\u5b57" + n; eq(u.intern() == u && ("\u5b57" + n).intern() == u, true);
        });
        s.test("names of countries", () -> {
            Locale id = new Locale("id", "ID"), en = Locale.ENGLISH;
            eq(new Locale("", "US").getDisplayCountry(en), "United States"); eq(new Locale("", "NL").getDisplayCountry(id), "Belanda"); eq(new Locale("", "JP").getDisplayCountry(id), "Jepang"); eq(new Locale("de", "CH").getDisplayCountry(en), "Switzerland");
            eq(Locale.JAPANESE.getDisplayLanguage(id), "Jepang"); eq(new Locale("ar").getDisplayLanguage(en), "Arabic"); eq(id.getDisplayLanguage(id), "Indonesia"); eq(id.getDisplayName(en), "Indonesian (Indonesia)");
            eq(Locale.getISOCountries().length, 249); eq(new Locale("", "BR").getISO3Country(), "BRA"); eq(Locale.getISOLanguages().length, 596); eq(id.getISO3Language(), "ind"); eq(Currency.getInstance(new Locale("", "SE")).getCurrencyCode(), "SEK"); eq(Currency.getInstance(id).getCurrencyCode(), "IDR");
            Set<String> n = new HashSet<>(); for (String c : Locale.getISOCountries()) n.add(new Locale("", c).getDisplayCountry(id)); eq(n.size(), 249);
        });
        s.test("sax", () -> {
            StringBuilder o = new StringBuilder();
            DefaultHandler2 h = new DefaultHandler2() {
                @Override public void startElement(String u, String l, String q, Attributes a) { o.append('<').append(u).append('|').append(l).append('|').append(q); for (int i = 0; i < a.getLength(); i++) o.append(' ').append(a.getQName(i)).append('=').append(a.getValue(i)); if (a.getIndex("tidak ada") != -1) o.append('!'); if (l.equals("svg") && !"24".equals(a.getValue("lebar"))) o.append('!'); }
                @Override public void endElement(String u, String l, String q) { o.append('/').append(q); }
                @Override public void characters(char[] c, int s, int n) { o.append(c, s, n); }
                @Override public void startCDATA() { o.append('['); }
                @Override public void comment(char[] c, int s, int n) { o.append('(').append(c, s, n).append(')'); }
            };
            String x = "<?xml version='1.0' encoding='utf-8'?>\n<!DOCTYPE svg [<!ENTITY saya \"aku\">]><svg xmlns='http://x' lebar='24'>\n<g a=\"1 &lt; 2\"/>é😀 &saya;<![CDATA[<&>]]><!--c--></svg>";
            XMLReader r = javax.xml.parsers.SAXParserFactory.newInstance().newSAXParser().getXMLReader(); r.setContentHandler(h); r.setProperty("http://xml.org/sax/properties/lexical-handler", h); r.setFeature("http://xml.org/sax/features/namespaces", true);
            r.parse(new InputSource(new ByteArrayInputStream(x.getBytes("UTF-8"))));
            String w = "<http://x|svg|svg lebar=24\n<http://x|g|g a=1 < 2/gé😀 aku[<&>(c)/svg"; eq(o.toString(), w);
            o.setLength(0); android.util.Xml.parse(new StringReader(x), h); eq(o.toString().replace("[", "").replace("(c)", ""), w.replace("[", "").replace("(c)", ""));
            try { android.util.Xml.parse("<a><b></a>", h); eq(1, 2); } catch (SAXParseException e) { eq(e.getMessage().contains("mismatched tag"), true); eq(e.getLineNumber(), 1); }
            try { android.util.Xml.parse("<a/>", new DefaultHandler2() { @Override public void startElement(String u, String l, String q, Attributes a) throws SAXException { throw new SAXException("cukup"); } }); eq(1, 2); } catch (SAXException e) { eq(e.getMessage(), "cukup"); }
        });
        s.test("forms of logcat", () -> {
            // these answer and end, they do not wait for more lines
            for (String o : new String[] { "-P", "-S", "-p" }) eq(run("logcat", o, "4321")[0], "0");
            // (lines are kept from the first time that somebody asks for them)
            run("logcat", "-d"); android.util.Log.i("Bentuk", "satu"); int u = android.os.Process.myUid();
            for (String[] w : new String[][] { { "epoch,uid", " *[0-9]{10}\\.[0-9]{3} " + u + " +4321 +[0-9]+ I Bentuk  : satu" }, { "brief uid", "I/Bentuk  \\(" + u + ": 4321\\): satu" }, { "year,usec,zone", "20[0-9]{2}-[0-9]{2}-[0-9]{2} [0-9:]{8}\\.[0-9]{6} [+-][0-9]{4} +4321 .*: satu" } }) {
                String[] r = run("logcat", "-d", "-v", w[0], "-s", "Bentuk"); String[] l = r[1].split("\n"); eq(l[l.length - 1].matches(w[1]) ? "" : l[l.length - 1], "");
            }
        });
        s.test("addresses", () -> {
            InetAddress a = InetAddress.getByName("2001:db8::1:0:5"); eq(a.getHostAddress(), "2001:db8::1:0:5"); eq(a.toString(), "/2001:db8::1:0:5"); eq(a.getHostName(), "2001:db8::1:0:5"); eq(new InetSocketAddress(a, 80).toString(), "2001:db8::1:0:5/2001:db8::1:0:5:80"); eq(Inet6Address.getByAddress(null, new byte[] { (byte) 0xfe, (byte) 0x80, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1 }, 1).getHostAddress(), "fe80::1%lo");
            eq(InetAddress.getByAddress(new byte[] { 127, 0, 0, 1 }).getHostName(), "localhost"); eq(InetAddress.getByAddress(new byte[] { 10, 9, 8, 7 }).getHostName(), "10.9.8.7"); eq(InetAddress.getByName("::1").getCanonicalHostName(), "ip6-localhost");
            try { InetAddress.getByName("tidak-ada.invalid"); eq(1, 2); } catch (UnknownHostException e) { eq(e.getMessage(), "Unable to resolve host \"tidak-ada.invalid\": No address associated with hostname"); }
        });
        s.test("network interfaces", () -> {
            List<String> l = new ArrayList<>(); for (NetworkInterface i : Collections.list(NetworkInterface.getNetworkInterfaces())) { l.add(i.getName()); eq(i.isUp(), true); eq(Collections.list(i.getInetAddresses()).isEmpty(), false); }
            Collections.sort(l); eq(l, Arrays.asList("lo", "wlan0")); eq(NetworkInterface.getByName("lo").isLoopback(), true); eq(NetworkInterface.getByInetAddress(InetAddress.getByName("127.0.0.1")).getName(), "lo"); eq(NetworkInterface.getByName("wlan0").getMTU(), 1500);
        });
        s.test("ends of connections", () -> {
            // the other side has to notice that a connection was closed, however that is done (tests/server.py says what it saw)
            String at = Suite.prop("debug.port"); if (at.isEmpty()) return; String me = "" + System.nanoTime(); int port; try { port = Integer.parseInt(new String(Suite.all(new URL("http://10.0.2.2:" + at + "/akhir").openStream()))); } catch (NumberFormatException e) { return; }
            java.util.function.Function<String, String> end = n -> { try (Socket q = new Socket("10.0.2.2", port)) { q.getOutputStream().write(("akhir " + me + n).getBytes()); return new String(Suite.all(q.getInputStream())); } catch (IOException e) { return "" + e; } };
            Socket a = new Socket("10.0.2.2", port); a.getOutputStream().write((me + "a").getBytes()); eq(a.getInputStream().read(), (int) '!'); a.close(); eq(end.apply("a"), "berakhir ");
            // while somebody waits for more of it
            Socket b = new Socket("10.0.2.2", port); b.getOutputStream().write((me + "b").getBytes()); eq(b.getInputStream().read(), (int) '!'); String[] r = { null };
            Thread t = new Thread(() -> { try { r[0] = "" + b.getInputStream().read(); } catch (IOException e) { r[0] = e.getMessage(); } }); t.start(); Thread.sleep(50); b.close(); t.join(3000); eq(r[0], "Socket closed"); eq(end.apply("b"), "berakhir ");
            java.nio.channels.SocketChannel c = java.nio.channels.SocketChannel.open(new InetSocketAddress("10.0.2.2", port)); c.write(java.nio.ByteBuffer.wrap((me + "c").getBytes())); eq(c.read(java.nio.ByteBuffer.allocate(9)), 1); c.close(); eq(end.apply("c"), "berakhir ");
            // it lives as long as it has another name
            Socket d = new Socket("10.0.2.2", port); d.getOutputStream().write((me + "d").getBytes()); eq(d.getInputStream().read(), (int) '!'); ParcelFileDescriptor m = ParcelFileDescriptor.fromSocket(d), p = m.dup(); m.close(); d.close();
            android.system.Os.write(p.getFileDescriptor(), "lagi".getBytes(), 0, 4); p.close(); eq(end.apply("d"), "berakhir lagi");
        });
        s.test("servers in the app", () -> {
            InetAddress here = InetAddress.getLoopbackAddress();
            // as players do it that keep what they play: a little web server for themselves
            try (ServerSocket l = new ServerSocket(0, 8, here)) {
                int port = l.getLocalPort(); eq(port > 1023, true); eq(l.getInetAddress(), here); try { new ServerSocket(port, 8, here).close(); eq(1, 2); } catch (BindException e) { }
                byte[] d = new byte[3_000_000]; new Random(4).nextBytes(d); String[] who = { null };
                Thread t = new Thread(() -> { try { for (int i = 0; i < 2; i++) try (Socket c = l.accept()) { who[0] = c.getInetAddress().isLoopbackAddress() + " " + (c.getPort() > 1023) + " " + (c.getLocalPort() == port); BufferedReader r = new BufferedReader(new InputStreamReader(c.getInputStream())); String q = r.readLine(); while (!r.readLine().isEmpty()) { } OutputStream o = c.getOutputStream(); o.write(("HTTP/1.1 200 OK\r\nContent-Length: " + d.length + "\r\nConnection: close\r\nX-Q: " + q + "\r\n\r\n").getBytes()); o.write(d); } } catch (IOException e) { who[0] = "" + e; } }); t.start();
                for (int i = 0; i < 2; i++) { HttpURLConnection h = (HttpURLConnection) new URL("http://127.0.0.1:" + port + "/lagu?" + i).openConnection(); eq(Arrays.equals(Suite.all(h.getInputStream()), d), true); eq(h.getHeaderField("X-Q"), "GET /lagu?" + i + " HTTP/1.1"); h.disconnect(); }
                t.join(3000); eq(who[0], "true true true");
                l.setSoTimeout(60); try { l.accept(); eq(1, 2); } catch (SocketTimeoutException e) { }
                // somebody waits, and it is closed
                l.setSoTimeout(0); String[] r = { null }; Thread w = new Thread(() -> { try { l.accept(); } catch (IOException e) { r[0] = e.getMessage(); } }); w.start(); Thread.sleep(50); l.close(); w.join(3000); eq(r[0], "Socket closed");
                try { new Socket(here, port); eq(1, 2); } catch (ConnectException e) { }
            }
            // the same with channels
            java.nio.channels.Selector q = java.nio.channels.Selector.open(); java.nio.channels.ServerSocketChannel l = java.nio.channels.ServerSocketChannel.open(); l.bind(new InetSocketAddress(here, 0)); int port = ((InetSocketAddress) l.getLocalAddress()).getPort(); l.configureBlocking(false); eq(l.accept(), null); l.register(q, java.nio.channels.SelectionKey.OP_ACCEPT); eq(q.selectNow(), 0);
            java.nio.channels.SocketChannel c = java.nio.channels.SocketChannel.open(new InetSocketAddress(here, port)); eq(q.select(3000), 1); q.selectedKeys().clear(); java.nio.channels.SocketChannel a = l.accept(); eq(((InetSocketAddress) a.getRemoteAddress()).getPort(), ((InetSocketAddress) c.getLocalAddress()).getPort()); eq(((InetSocketAddress) c.getRemoteAddress()).getPort(), port);
            a.configureBlocking(false); java.nio.ByteBuffer b = java.nio.ByteBuffer.allocate(10); eq(a.read(b), 0); a.register(q, java.nio.channels.SelectionKey.OP_READ); c.write(java.nio.ByteBuffer.wrap("halo".getBytes())); eq(q.select(3000), 1); q.selectedKeys().clear(); eq(a.read(b), 4);
            c.close(); eq(q.select(3000), 1); eq(a.read(b), -1); a.close(); l.close(); q.close();
        });
        s.test("live objects in parcels", () -> {
            // a bundle is read when the parcel that it came with is long gone, and its places are taken by others
            Bundle b = new Bundle(); Binder x = new Binder(), y = new Binder(); b.putBinder("x", x); b.putBinder("y", y); Parcel p = Parcel.obtain(); p.writeBundle(b); p.setDataPosition(0); Bundle c = p.readBundle(); p.recycle();
            Parcel q = Parcel.obtain(); for (int i = 0; i < 9; i++) q.writeStrongBinder(new Binder()); eq(c.getBinder("x") == x, true); eq(c.getBinder("y") == y, true);
            try { q.marshall(); eq(1, 2); } catch (RuntimeException e) { } q.recycle();
        });
        s.test("copies", () -> {
            File a = new File(s.getCacheDir(), "a"), b = new File(s.getCacheDir(), "b"); byte[] d = new byte[700_001]; new Random(3).nextBytes(d); try (FileOutputStream o = new FileOutputStream(a)) { o.write(d); }
            Object n = Class.forName("android.os.FileUtils").getMethod("copy", File.class, File.class).invoke(null, a, b); eq(n, 700_001L); eq(Arrays.equals(java.nio.file.Files.readAllBytes(b.toPath()), d), true);
            ParcelFileDescriptor[] p = ParcelFileDescriptor.createPipe(); new Thread(() -> { try (OutputStream o = new ParcelFileDescriptor.AutoCloseOutputStream(p[1])) { o.write(d, 0, 50_000); Thread.sleep(5); o.write(d, 50_000, 50_000); } catch (Exception e) { } }).start();
            try (InputStream i = new ParcelFileDescriptor.AutoCloseInputStream(p[0]); FileOutputStream o = new FileOutputStream(b)) { n = Class.forName("android.os.FileUtils").getMethod("copy", InputStream.class, OutputStream.class).invoke(null, i, o); } eq(n, 100_000L); eq(b.length(), 100_000L); a.delete(); b.delete();
        });
        s.test("class names with slashes", () -> {
            // native code asks like this; nobody else needs the first of these classes, so it is not there yet
            ClassLoader l = s.getClassLoader(); eq(l.loadClass("java/util/zip/CheckedOutputStream").getName(), "java.util.zip.CheckedOutputStream"); eq(l.loadClass("java/lang/String"), String.class); eq(l.loadClass("id/tinydroid/suite/Suite"), Suite.class);
            for (String n : new String[] { "java/util/NobodyHasThis", "java.util.NobodyHasThis" }) try { l.loadClass(n); eq(1, 2); } catch (ClassNotFoundException e) { }
            try { Class.forName("java/lang/String"); eq(1, 2); } catch (ClassNotFoundException e) { }
        });
        // both of these ended an app that was only shown its songs
        s.test("other scripts in Latin letters", () -> {
            android.icu.text.Transliterator t = android.icu.text.Transliterator.getInstance("Any-Latin; Latin-ASCII"); eq(t.transliterate("\u041f\u0440\u0438\u0432\u0435\u0442 \u00e9 \u3072\u3089\u304c\u306a"), "Privet e hiragana");
        });
        s.test("a window's number", () -> {
            Object[] r = { null, null }; java.util.concurrent.CountDownLatch l = new java.util.concurrent.CountDownLatch(1); android.view.View v = s.getWindow().getDecorView();
            s.runOnUiThread(() -> { r[0] = v.getWindowId(); r[1] = new android.view.View(s).getWindowId(); l.countDown(); }); l.await(); android.view.WindowId w = (android.view.WindowId) r[0];
            eq(w != null && w.equals(v.getWindowId()), true); eq(r[1], null); eq(w.isFocused(), v.hasWindowFocus());
        });
    }
}
