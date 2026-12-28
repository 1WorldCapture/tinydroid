package id.tinydroid.suite;

import android.content.*;
import android.content.res.Configuration;
import android.content.res.loader.*;
import android.media.*;
import android.net.*;
import android.os.ParcelFileDescriptor;
import android.system.*;
import java.io.*;
import java.nio.*;
import java.util.Arrays;

/** Parts of the platform that apps with native libraries rely on. */
class Parts {
    static void eq(Object a, Object b) { Suite.eq(a, b); }
    public static class Tunnel extends VpnService { }
    static int tunnels(Suite s) { ConnectivityManager c = s.getSystemService(ConnectivityManager.class); int n = 0; for (Network w : c.getAllNetworks()) if (c.getNetworkCapabilities(w).hasTransport(NetworkCapabilities.TRANSPORT_VPN)) { n++; eq(c.getLinkProperties(w).getInterfaceName(), "tun0"); } return n; }
    /** A table that gives one colour another value, as libraries for colours of the user's choice make them at run time */
    static byte[] table(int id, int color) {
        int type = id >> 16 & 255, entry = id & 65535; String[] types = new String[type]; Arrays.fill(types, "color");
        byte[] global = pool(), t = pool(types), k = pool("lain");
        ByteBuffer spec = le(16 + 4 * (entry + 1)); spec.putInt(0x100202).putInt(spec.capacity()).putInt(type).putInt(entry + 1);
        int start = 84 + 4 * (entry + 1); ByteBuffer of = le(start + 16); of.putInt(0x540201).putInt(of.capacity()).putInt(type).putInt(entry + 1).putInt(start).putInt(64); of.position(84); for (int i = 0; i < entry; i++) of.putInt(-1); of.putInt(0).putInt(8).putInt(0).putInt(0x1d000008).putInt(color);
        int size = 288 + t.length + k.length + spec.capacity() + of.capacity();
        ByteBuffer o = le(12 + global.length + size); o.putInt(0xc0002).putInt(o.capacity()).putInt(1).put(global).putInt(0x1200200).putInt(size).putInt(id >>> 24); int name = o.position(); for (char c : "id.tinydroid.suite".toCharArray()) o.putChar(c); o.position(name + 256);
        o.putInt(288).putInt(type).putInt(288 + t.length).putInt(1).putInt(0).put(t).put(k).put(spec.array()).put(of.array()); return o.array();
    }
    static ByteBuffer le(int n) { return ByteBuffer.allocate(n).order(ByteOrder.LITTLE_ENDIAN); }
    static byte[] pool(String... l) {
        ByteBuffer d = le(256); int[] at = new int[l.length]; for (int i = 0; i < l.length; i++) { at[i] = d.position(); d.put((byte) l[i].length()).put((byte) l[i].length()).put(l[i].getBytes()).put((byte) 0); } while (d.position() % 4 != 0) d.put((byte) 0);
        int start = 28 + 4 * l.length; ByteBuffer o = le(start + d.position()); o.putInt(0x1c0001).putInt(o.capacity()).putInt(l.length).putInt(0).putInt(0x100).putInt(start).putInt(0); for (int x : at) o.putInt(x); o.put(d.array(), 0, d.position()); return o.array();
    }
    static native int children(); static native int childrenElsewhere(); static native int program(); static native int terminal(); static native int files(int a, int b); static native int muxer(int fd); static native int platform();
    /** Everything that is in a film: a line for each track, and one for each sample in it */
    static String film(MediaExtractor e) {
        StringBuilder o = new StringBuilder(); ByteBuffer b = ByteBuffer.allocateDirect(1 << 18);
        for (int t = 0; t < e.getTrackCount(); t++) {
            MediaFormat f = e.getTrackFormat(t); o.append(f.getString(MediaFormat.KEY_MIME)).append(f.containsKey(MediaFormat.KEY_WIDTH) ? " " + f.getInteger(MediaFormat.KEY_WIDTH) + "x" + f.getInteger(MediaFormat.KEY_HEIGHT) : " " + f.getInteger(MediaFormat.KEY_SAMPLE_RATE) + " " + f.getInteger(MediaFormat.KEY_CHANNEL_COUNT));
            for (int k = 0; k < 2; k++) if (f.containsKey("csd-" + k)) o.append(' ').append(f.getByteBuffer("csd-" + k)); o.append('\n');
            e.selectTrack(t); e.seekTo(0, MediaExtractor.SEEK_TO_PREVIOUS_SYNC); long first = -1;
            for (int n; (n = e.readSampleData(b, 0)) >= 0; e.advance()) { if (first < 0) first = e.getSampleTime(); int sum = 0; for (int i = 0; i < n; i++) sum = sum * 31 + b.get(i); o.append((e.getSampleTime() + 500) / 1000).append(' ').append(n).append(' ').append(sum).append(' ').append(e.getSampleFlags()).append('\n'); }
            e.unselectTrack(t);
        }
        return o.toString();
    }
    /** Writes all of that into another file. */
    static File copy(Suite s, MediaExtractor e, int format, int turned) throws IOException {
        File f = new File(s.getFilesDir(), "salinan." + format); MediaMuxer m = new MediaMuxer(f.getPath(), format); m.setOrientationHint(turned); m.setLocation(-6.2f, 106.8f);
        int n = e.getTrackCount(); for (int t = 0; t < n; t++) { m.addTrack(e.getTrackFormat(t)); e.selectTrack(t); } e.seekTo(0, MediaExtractor.SEEK_TO_PREVIOUS_SYNC); m.start();
        ByteBuffer b = ByteBuffer.allocateDirect(1 << 18); MediaCodec.BufferInfo i = new MediaCodec.BufferInfo();
        for (int k; (k = e.readSampleData(b, 100)) >= 0; e.advance()) { i.set(100, k, e.getSampleTime(), e.getSampleFlags()); m.writeSampleData(e.getSampleTrackIndex(), b, i); }
        for (int t = 0; t < n; t++) e.unselectTrack(t); m.stop(); m.release(); return f;
    }
    static MediaExtractor open(Suite s, int raw) throws IOException { MediaExtractor e = new MediaExtractor(); try (android.content.res.AssetFileDescriptor a = s.getResources().openRawResourceFd(raw)) { e.setDataSource(a.getFileDescriptor(), a.getStartOffset(), a.getLength()); } return e; }
    static void all(Suite s) {
        s.test("films are written", () -> {
            for (int[] k : new int[][] { { R.raw.mp4_dua, 0 }, { R.raw.hevc_gambar, 0 }, { R.raw.m4a_judul, 2 }, { R.raw.opus_dua, 1 }, { R.raw.ogg_dua, 1 } }) {
                MediaExtractor e = open(s, k[0]); String was = film(e); File f = copy(s, e, k[1], k[0] == R.raw.mp4_dua ? 90 : 0); e.release();
                MediaExtractor x = new MediaExtractor(); x.setDataSource(f.getPath()); eq(film(x), was); if (k[0] == R.raw.mp4_dua) eq(x.getTrackFormat(0).containsKey(MediaFormat.KEY_ROTATION) || x.getTrackFormat(1).containsKey(MediaFormat.KEY_ROTATION), true); x.release(); f.renameTo(new File(f.getPath() + "." + k[0]));
            }
            MediaMuxer m = new MediaMuxer(new File(s.getFilesDir(), "x").getPath(), 0); try { m.addTrack(MediaFormat.createAudioFormat("audio/opus", 48000, 2)); eq(1, 2); } catch (IllegalStateException e) { } m.release();
        });
        if (Parts.class.getClassLoader().getResource("lib/arm64-v8a/libchild.so") != null) {
            System.loadLibrary("child"); System.loadLibrary("parts");
            s.test("fonts, configurations, cameras and the log for native code", () -> { for (int k = 0; k < 2; k++) eq(platform(), 0); });
            s.test("programs that native code starts", () -> { for (int k = 0; k < 2; k++) { eq(children(), 17); eq(childrenElsewhere(), 17); } eq(program(), 3); });
            s.test("films that native code writes", () -> { File f = new File(s.getCacheDir(), "f.m4a"); try (ParcelFileDescriptor p = ParcelFileDescriptor.open(f, 0x3c000000)) { eq(muxer(p.getFd()), 7); } MediaExtractor e = new MediaExtractor(); e.setDataSource(f.getPath()); String[] l = film(e).split("\n"); eq(l[0].startsWith("audio/mp4a-latm 44100 2 "), true); eq(l[1].split(" ")[0] + " " + l[2].split(" ")[0] + " " + l.length, "0 23 3"); e.release(); f.delete(); });
            s.test("times and locks of files", () -> { File f = new File(s.getCacheDir(), "kunci"); Suite.write(f, "x"); try (FileInputStream a = new FileInputStream(f); FileInputStream b = new FileInputStream(f); ParcelFileDescriptor p = ParcelFileDescriptor.dup(a.getFD()); ParcelFileDescriptor q = ParcelFileDescriptor.dup(b.getFD())) { eq(files(p.getFd(), q.getFd()), 9); } eq(f.lastModified(), 1500000000250L); f.delete(); });
            s.test("a terminal", () -> { for (int k = 0; k < 2; k++) eq(terminal(), 17); });
        }
        s.test("resources made at run time", () -> {
            Context c = s.createConfigurationContext(new Configuration()); int was = c.getColor(R.color.uji_warna);
            for (int k = 0; k < 2; k++) {
                FileDescriptor f = Os.memfd_create("warna", 0); byte[] t = table(R.color.uji_warna, 0xff123456 + k); eq(Os.write(f, t, 0, t.length), t.length);
                ResourcesLoader l = new ResourcesLoader(); try (ParcelFileDescriptor p = ParcelFileDescriptor.dup(f)) { l.addProvider(ResourcesProvider.loadFromTable(p, null)); } Os.close(f);
                c.getResources().addLoaders(l); eq(c.getColor(R.color.uji_warna), 0xff123456 + k); c.getResources().removeLoaders(l); eq(c.getColor(R.color.uji_warna), was);
            }
            try (ParcelFileDescriptor p = ParcelFileDescriptor.open(new File(s.getPackageCodePath()), ParcelFileDescriptor.MODE_READ_ONLY)) { ResourcesLoader l = new ResourcesLoader(); l.addProvider(ResourcesProvider.loadFromApk(p)); l.addProvider(ResourcesProvider.empty(new android.content.res.loader.AssetsProvider() { })); c.getResources().addLoaders(l); eq(c.getColor(R.color.uji_warna), was); }
            try (ParcelFileDescriptor p = ParcelFileDescriptor.open(new File("/proc/self/maps"), ParcelFileDescriptor.MODE_READ_ONLY)) { ResourcesProvider.loadFromTable(p, null); eq(1, 2); } catch (IOException e) { }
        });
        s.test("a network of an app's own", () -> {
            Intent i = VpnService.prepare(s); eq(i != null, true); eq(new Tunnel().new Builder().addAddress("10.1.2.3", 24).establish(), null);
            Intent q = new Intent(s, Buku.Minta.class).putExtra("i", i);
            eq(Buku.ask(s, q, "Batal"), "9 0"); eq(VpnService.prepare(s) != null, true); eq(Buku.ask(s, q, "OK"), "9 -1"); eq(VpnService.prepare(s), null); eq(tunnels(s), 0);
            try (ParcelFileDescriptor p = new Tunnel().new Builder().setSession("uji").setMtu(1400).addAddress("10.1.2.3", 24).addRoute("0.0.0.0", 0).addDnsServer("10.1.2.1").establish()) {
                byte[] b = new byte[1400]; b[0] = 0x45; eq(Os.write(p.getFileDescriptor(), b, 0, 40), 40);
                try { Os.read(p.getFileDescriptor(), b, 0, 1400); eq(1, 2); } catch (ErrnoException e) { eq(e.errno, OsConstants.EAGAIN); }
                StructPollfd f = new StructPollfd(); f.fd = p.getFileDescriptor(); f.events = (short) (OsConstants.POLLIN | OsConstants.POLLOUT); eq(Os.poll(new StructPollfd[] { f }, 0), 1); eq((int) f.revents, OsConstants.POLLOUT); eq(tunnels(s), 1);
            }
            eq(tunnels(s), 0); eq(new Tunnel().protect(new java.net.Socket()), true);
        });
    }
}
