package id.tinydroid.suite;

import android.database.*;
import android.database.sqlite.*;
import android.os.*;
import java.io.*;
import static id.tinydroid.suite.Suite.eq;

/** Details of files, SQLite and system calls that are easy to get wrong. */
final class Read {
    static native int calls(String dir);
    static void all(Suite s) {
        s.test("read: conditions without an end", () -> {
            // apps put one together of as many parts as they have rows; from a thousand on SQLite says no on a phone
            try (SQLiteDatabase d = SQLiteDatabase.create(null)) {
                d.execSQL("CREATE TABLE t(a)"); d.execSQL("INSERT INTO t VALUES(7)");
                for (int n : new int[] { 900, 60000 }) {
                    StringBuilder q = new StringBuilder("SELECT count(*) FROM t WHERE a=-1"); for (int i = 0; i < n; i++) q.append(" OR a=").append(i);
                    try { eq(DatabaseUtils.longForQuery(d, q.toString(), null), 1L); eq(n, 900); } catch (SQLiteException e) { eq(n, 60000); eq(e.getMessage().startsWith("Expression tree is too large (maximum depth 1000)"), true); }
                }
            }
        });
        s.test("read: how much there is of a file that an app makes", () -> {
            HandlerThread t = new HandlerThread("made"); t.start(); byte[] all = new byte[5000]; for (int i = 0; i < all.length; i++) all[i] = (byte) i;
            ParcelFileDescriptor p = s.getSystemService(android.os.storage.StorageManager.class).openProxyFileDescriptor(ParcelFileDescriptor.MODE_READ_ONLY, new ProxyFileDescriptorCallback() {
                public long onGetSize() { return all.length; } public void onRelease() { }
                public int onRead(long at, int n, byte[] b) { int k = (int) Math.min(n, all.length - at); System.arraycopy(all, (int) at, b, 0, k); return k; }
            }, new Handler(t.getLooper()));
            // (many read into an array of this size)
            try (InputStream i = new ParcelFileDescriptor.AutoCloseInputStream(p)) { eq(i.available(), 5000); eq(i.read(new byte[1200]), 1200); eq(i.available(), 3800); eq(i.skip(3800), 3800L); eq(i.available(), 0); }
            t.quit();
        });
        s.test("read: calls of the system", () -> { System.loadLibrary("read"); eq(calls(s.getCacheDir().getPath()), 0); });
    }
}
