package id.tinydroid.home;

import android.app.AlertDialog;
import android.content.*;
import android.net.Uri;
import android.view.*;
import android.widget.*;
import java.io.*;
import java.util.*;
import tinydroid.Browse;
import tinydroid.Bundles;
import tinydroid.Store;
import tinydroid.Sys;

/** The file manager. The list itself is the one that the picker shows. */
public class Berkas extends Browse {
    /** Files that wait to be put down somewhere, and whether they leave their old place */
    private final ArrayList<File> held = new ArrayList<>();
    private boolean moving, busy;

    @Override protected String name() { return "Berkas"; }
    @Override protected void onResume() { super.onResume(); bar(); }
    @Override public void go(File d) { marked.clear(); super.go(d); bar(); }
    @Override public void onBackPressed() { if (!marked.isEmpty()) { marked.clear(); bar(); refresh(); } else super.onBackPressed(); }

    private void add(String s, boolean strong, Runnable r) { LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(-2, dp(40)); p.setMarginEnd(dp(4)); foot.addView(button(s, strong ? BLUE : 0, strong ? -1 : BLUE, r), p); }
    private void bar() {
        foot.removeAllViews();
        title.setText(marked.isEmpty() ? "Berkas" : marked.size() + " dipilih");
        if (!marked.isEmpty()) {
            foot.setPadding(dp(8), dp(8), dp(8), dp(8));
            add("Salin", false, () -> hold(false)); add("Pindah", false, () -> hold(true)); add("Bagikan", false, () -> share(new ArrayList<>(marked))); add("Hapus", false, () -> delete(new ArrayList<>(marked)));
        } else if (!held.isEmpty()) {
            foot.setPaddingRelative(dp(16), dp(8), dp(12), dp(8));
            foot.addView(text(held.size() == 1 ? held.get(0).getName() : held.size() + " berkas", 14, INK, "sans-serif"), new LinearLayout.LayoutParams(0, -2, 1));
            add("Batal", false, () -> { held.clear(); bar(); }); add(moving ? "Pindahkan ke sini" : "Salin ke sini", true, this::drop);
        }
        foot.setVisibility(foot.getChildCount() > 0 ? View.VISIBLE : View.GONE);
    }
    private void hold(boolean move) { held.clear(); held.addAll(marked); moving = move; marked.clear(); bar(); refresh(); }
    /** Big things go in the background; the list shows them when they are there. */
    private void work(String done, Work w) {
        if (busy) { Toast.makeText(this, "Masih mengerjakan yang tadi", 0).show(); return; }
        busy = true;
        new Thread(() -> {
            String e = null;
            try { w.run(); } catch (IOException x) { e = String.valueOf(x.getMessage()); }
            String bad = e;
            runOnUiThread(() -> { busy = false; Toast.makeText(this, bad == null ? done : "Gagal: " + bad, 0).show(); if (!isDestroyed()) { fill(); bar(); } });
        }, "files").start();
    }
    interface Work { void run() throws IOException; }
    private void drop() {
        File to = dir;
        List<File> l = new ArrayList<>(held);
        boolean m = moving;
        for (File f : l) if ((to.getPath() + "/").startsWith(f.getPath() + "/")) { Toast.makeText(this, "Folder tidak bisa ditaruh di dalam dirinya sendiri", 1).show(); return; }
        held.clear();
        bar();
        work(m ? "Dipindahkan" : "Disalin", () -> { for (File f : l) { if (m && f.getParentFile().equals(to)) continue; File n = Store.fresh(to, null, f.getName()); if (!m) Store.copy(f, n); else if (!Store.move(f, n)) throw new IOException(f.getName()); } });
    }
    private void mark(Item i) { if (!marked.remove(i.file)) marked.add(i.file); bar(); refresh(); }
    @Override protected void choose(Item i) { if (!marked.isEmpty()) mark(i); else open(i); }

    @Override protected void hold(Item i) {
        if (!marked.isEmpty()) { mark(i); return; }
        ArrayList<String> n = new ArrayList<>(); ArrayList<Runnable> r = new ArrayList<>();
        List<File> one = Collections.singletonList(i.file);
        if (!i.dir) { n.add("Buka dengan"); r.add(() -> with(i)); n.add("Bagikan"); r.add(() -> share(one)); }
        n.add("Pilih"); r.add(() -> mark(i));
        n.add("Ubah nama"); r.add(() -> ask("Ubah nama", i.name, "Simpan", s -> { File f = new File(dir, Store.clean(s)); if (f.exists() || !i.file.renameTo(f)) Toast.makeText(this, "Nama itu tidak bisa dipakai", 0).show(); fill(); }));
        n.add("Salin"); r.add(() -> { marked.clear(); marked.add(i.file); hold(false); });
        n.add("Pindah"); r.add(() -> { marked.clear(); marked.add(i.file); hold(true); });
        n.add("Hapus"); r.add(() -> delete(one));
        n.add("Rincian"); r.add(() -> about(i));
        n.add("Buka folder di PC"); r.add(() -> Sys.host("reveal " + i.file.getPath()));
        new AlertDialog.Builder(this).setTitle(i.name).setItems(n.toArray(new String[0]), (d, k) -> r.get(k).run()).show();
    }
    @Override protected void more(View v) {
        PopupMenu m = new PopupMenu(this, v);
        String[] n = { "Urut nama", "Terbaru dulu", "Terbesar dulu" };
        for (int k = 0; k < 3; k++) { int q = k; m.getMenu().add((sort == k ? "✓ " : "") + n[k]).setOnMenuItemClickListener(x -> { sort = q; fill(); return true; }); }
        m.getMenu().add("Folder baru").setOnMenuItemClickListener(x -> { ask("Folder baru", "", "Buat", s -> { if (!new File(dir, Store.clean(s)).mkdir()) Toast.makeText(this, "Folder tidak bisa dibuat", 0).show(); fill(); }); return true; });
        m.getMenu().add("Pilih semua").setOnMenuItemClickListener(x -> { for (Item i : items) marked.add(i.file); bar(); refresh(); return true; });
        m.getMenu().add("Buka folder di PC").setOnMenuItemClickListener(x -> { Sys.host("reveal " + dir.getPath()); return true; });
        m.show();
    }
    interface Said { void say(String s); }
    private void ask(String title, String was, String ok, Said r) {
        EditText e = new EditText(this);
        e.setSingleLine(); e.setText(was);
        int i = was.lastIndexOf('.');
        e.setSelection(0, i > 0 ? i : was.length());
        FrameLayout f = new FrameLayout(this);
        f.setPadding(dp(20), dp(8), dp(20), 0); f.addView(e);
        new AlertDialog.Builder(this).setTitle(title).setView(f).setNegativeButton("Batal", null).setPositiveButton(ok, (d, w) -> { String s = e.getText().toString().trim(); if (!s.isEmpty() && !s.equals(was)) r.say(s); }).show();
        e.requestFocus();
    }
    private void delete(List<File> l) {
        new AlertDialog.Builder(this).setTitle(l.size() == 1 ? "Hapus " + l.get(0).getName() + "?" : "Hapus " + l.size() + " berkas?").setMessage("Yang sudah dihapus tidak bisa dikembalikan.").setNegativeButton("Batal", null)
            .setPositiveButton("Hapus", (d, w) -> { marked.clear(); work("Dihapus", () -> { for (File f : l) if (!Store.remove(f)) throw new IOException(f.getName()); }); }).show();
    }
    private void about(Item i) {
        String s = "Tempat: " + i.file.getParent().replace("/storage/emulated/0", "Penyimpanan") + "\nDiubah: " + Store.date(i.time);
        if (i.dir) { String[] l = i.file.list(); s += "\nIsi: " + (l == null ? 0 : l.length); } else s += "\nUkuran: " + Store.size(i.size) + "\nJenis: " + i.mime;
        s += "\nSisa ruang: " + Store.size(Store.ROOT.getUsableSpace());
        new AlertDialog.Builder(this).setTitle(i.name).setMessage(s).setPositiveButton("Tutup", null).show();
    }

    // ---- opening ----
    private Intent view(Item i) { return new Intent(Intent.ACTION_VIEW).setDataAndType(Store.uri(i.file), i.mime).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION); }
    private void with(Item i) { startActivity(Intent.createChooser(view(i), null)); }
    private void open(Item i) {
        boolean many = Bundles.named(i.name);
        if (i.mime.equals("application/vnd.android.package-archive") || many && Bundles.holds(i.file)) {
            new AlertDialog.Builder(this).setTitle("Pasang " + i.name + "?").setMessage("Aplikasi disalin ke Tinydroid dan muncul di layar beranda.").setNegativeButton("Batal", null)
                .setPositiveButton("Pasang", (d, w) -> work("Terpasang, lihat di beranda", () -> { if (many) Bundles.unpack(i.file); else Store.copy(i.file, Store.fresh(new File("/data/app"), i.mime, i.name)); })).show();
        } else if (i.mime.startsWith("image/") && !i.mime.contains("svg") || i.mime.startsWith("text/") || i.mime.equals("application/json") || i.mime.equals("application/javascript")) startActivity(new Intent(this, Lihat.class).putExtra("file", i.file.getPath()).setType(i.mime));
        else with(i);
    }
    private void share(List<File> l) {
        ArrayList<Uri> u = new ArrayList<>();
        String t = null;
        for (File f : l) { if (f.isDirectory()) { Toast.makeText(this, "Folder tidak bisa dibagikan", 0).show(); return; } u.add(Store.uri(f)); String m = Store.mime(f.getName()); t = t == null || t.equals(m) ? m : "*/*"; }
        Intent i = u.size() == 1 ? new Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, u.get(0)) : new Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, u);
        marked.clear();
        startActivity(Intent.createChooser(i.setType(t), null));
    }
}
