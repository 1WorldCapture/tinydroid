package id.tinydroid.home;

import android.app.Activity;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.os.Bundle;
import android.view.*;
import android.widget.*;
import java.util.*;
import tinydroid.Browse;
import tinydroid.Setelan;

/** What can be chosen: how many pictures a second, whether games may take what they want, and whether the status bar counts pictures. */
public class Atur extends Activity {
    private final List<Runnable> marks = new ArrayList<>();
    private int dp(float v) { return Math.round(v * getResources().getDisplayMetrics().density); }
    private TextView text(String s, float sp, int color, String font) { TextView t = new TextView(this); t.setText(s); t.setTextSize(sp); t.setTextColor(color); t.setTextAlignment(View.TEXT_ALIGNMENT_VIEW_START); t.setTypeface(Typeface.create(font, 0)); return t; }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.WHITE);
        TextView title = text("Setelan", 20, Color.WHITE, "sans-serif-medium");
        title.setGravity(Gravity.CENTER_VERTICAL); title.setBackgroundColor(Browse.DEEP); title.setPadding(dp(20), dp(24), dp(20), 0);
        root.addView(title, new LinearLayout.LayoutParams(-1, dp(80)));
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setPadding(0, dp(8), 0, dp(24));
        ScrollView s = new ScrollView(this);
        s.addView(l);
        root.addView(s, new LinearLayout.LayoutParams(-1, 0, 1));

        section(l, "Gambar per detik (FPS)");
        String[] what = { "Hanya menggambar kalau ada yang berubah, seirama dengan monitor (sekitar 60). Paling hemat.", "Gerakan lebih kasar, CPU paling santai.", "Pas untuk kebanyakan monitor.", "Untuk monitor 90 Hz ke atas.", "Untuk monitor 120 Hz ke atas, paling berat." };
        for (int i = 0; i < Setelan.FPS.length; i++) {
            int n = Setelan.FPS[i];
            row(l, n == 0 ? "Dinamis" : n + " FPS", what[i], true, () -> Setelan.fps() == n, () -> Setelan.fps(n));
        }
        l.addView(new Track(), new LinearLayout.LayoutParams(-1, dp(64)));
        TextView t = text("Contoh gerakan dengan pilihan di atas. Kalau sebuah aplikasi lebih berat dari pilihan ini, jumlahnya dibagi rata, misalnya 120 menjadi 60, supaya gerakannya tidak tersendat. Game tidak dibagi: setiap gambarnya tampil begitu jadi, dan game Unity yang biasanya berhenti di 60 ikut naik ke 90 atau 120. Kalau sebuah game jadi berjalan terlalu cepat, pilih 60.", 13, 0xff5b6b8a, "sans-serif");
        t.setPadding(dp(20), 0, dp(20), dp(8));
        l.addView(t);
        section(l, "Mode game");
        String[] game = { "Otomatis", "Nyala", "Mati" }, why = { "Nyala sendiri kalau yang dibuka adalah game.", "Untuk semua aplikasi, juga yang bukan game.", "Game pun memakai RAM sehemat aplikasi lain." };
        for (int i = 0; i < Setelan.GAME.length; i++) { String n = Setelan.GAME[i]; row(l, game[i], why[i], true, () -> Setelan.game().equals(n), () -> Setelan.game(n)); }
        t = text("Selama mode game, RAM tidak dibatasi, dan gambarnya tetap 60 per detik kecuali dipilih lain di atas. Semuanya berakhir begitu game ditutup.", 13, 0xff5b6b8a, "sans-serif");
        t.setPadding(dp(20), 0, dp(20), dp(8));
        l.addView(t);
        section(l, "Prosesor");
        row(l, "Beberapa inti sekaligus", "Aplikasi yang sedang banyak menghitung memakai sampai empat inti, jadi lebih cepat selesai. Matikan kalau sebuah aplikasi jadi bermasalah. Berlaku mulai aplikasi berikutnya yang dibuka.", false, Setelan::many, () -> Setelan.many(!Setelan.many()));
        section(l, "Gambar game (OpenGL)");
        String[] gl = { "Otomatis", "Kartu grafis", "Prosesor" }, for_ = { "Kartu grafis untuk game, prosesor untuk aplikasi lain.", "Untuk semua aplikasi. Drivernya sendiri bisa memakai ratusan MB RAM.", "Paling hemat RAM. Pilih ini kalau gambar sebuah game rusak." };
        for (int i = 0; i < Setelan.GL.length; i++) { String n = Setelan.GL[i]; row(l, gl[i], for_[i], true, () -> Setelan.gl().equals(n), () -> Setelan.gl(n)); }
        row(l, "Langsung ke jendela", "Gambar dari kartu grafis tampil tanpa disalin dulu, jadi lebih cepat. Matikan kalau gambar sebuah game kosong atau berkedip.", false, Setelan::straight, () -> Setelan.straight(!Setelan.straight()));
        t = text("Berlaku mulai aplikasi berikutnya yang dibuka.", 13, 0xff5b6b8a, "sans-serif");
        t.setPadding(dp(20), 0, dp(20), dp(8));
        l.addView(t);
        section(l, "Halaman web");
        String[] web = { "Otomatis", "Juga yang tidak terlihat", "Mati" }, when = { "Chrome atau Chromium di komputer ini jalan, tanpa jendela, hanya selama ada halaman web yang terlihat di aplikasi.", "Aplikasi yang memuat halaman di balik layar ikut dilayani. Lebih boros RAM.", "Aplikasi hanya mendapat tombol untuk membuka halamannya di browser komputer." };
        for (int i = 0; i < Setelan.WEB.length; i++) { String n = Setelan.WEB[i]; row(l, web[i], when[i], true, () -> Setelan.web().equals(n), () -> Setelan.web(n)); }
        t = text("RAM browser itu tidak termasuk angka di bilah status: ditulis terpisah, misalnya 38 MB + web 140 MB.", 13, 0xff5b6b8a, "sans-serif");
        t.setPadding(dp(20), 0, dp(20), dp(8));
        l.addView(t);
        section(l, "Perangkat");
        row(l, "Bahasa dan waktu", "Bahasa, wilayah, zona waktu, dan format jam. Selama tidak dipilih, semuanya seperti komputer ini.", false, null, () -> startActivity(new android.content.Intent().setClassName("android", "tinydroid.Tempat")));
        section(l, "Bar atas");
        row(l, "Tampilkan FPS", "Berapa gambar yang benar-benar tampil dalam satu detik terakhir.", false, Setelan::meter, () -> Setelan.meter(!Setelan.meter()));
        // a device in a browser has no disk
        long[] w = Setelan.written();
        if (w[0] + w[1] > 0) {
            section(l, "SSD");
            row(l, "Cache di RAM", "Video dan gambar sementara dari aplikasi tidak ditulis ke SSD. Berlaku mulai aplikasi berikutnya yang dibuka.", false, () -> !Setelan.safe(), () -> Setelan.safe(!Setelan.safe()));
            TextView n = text("Sejak Tinydroid dibuka: " + size(w[0]) + " ditulis ke SSD, " + size(w[1]) + " cukup di RAM.", 13, 0xff5b6b8a, "sans-serif");
            n.setPadding(dp(20), 0, dp(20), dp(8));
            l.addView(n);
        }
        setContentView(root);
    }
    private static String size(long n) { return String.format(Locale.getDefault(), n < 10 << 20 ? "%.1f MB" : "%.0f MB", n / 1048576f); }
    private void section(LinearLayout l, String s) { TextView t = text(s, 14, Browse.BLUE, "sans-serif-medium"); t.setPadding(dp(20), dp(16), dp(20), dp(4)); l.addView(t); }
    private interface Is { boolean on(); }
    /** A line to tap: a circle for one of several, a square for on and off. */
    private void row(LinearLayout l, String name, String about, boolean one, Is is, Runnable set) {
        LinearLayout r = new LinearLayout(this);
        r.setGravity(Gravity.CENTER_VERTICAL); r.setPadding(dp(20), dp(10), dp(20), dp(10));
        r.setBackground(new RippleDrawable(ColorStateList.valueOf(0x1f1f57c3), null, new ColorDrawable(-1)));
        LinearLayout c = new LinearLayout(this);
        c.setOrientation(LinearLayout.VERTICAL);
        c.addView(text(name, 16, Browse.INK, "sans-serif"));
        c.addView(text(about, 13, 0xff5b6b8a, "sans-serif"));
        r.addView(c, new LinearLayout.LayoutParams(0, -2, 1));
        View m = new View(this) {
            final Paint p = new Paint(1);
            @Override protected void onDraw(Canvas g) {
                float x = getWidth() / 2f, y = getHeight() / 2f, k = dp(9), w = dp(2);
                boolean on = is.on();
                p.setColor(on ? Browse.BLUE : 0xff8a99b5);
                p.setStyle(on && !one ? Paint.Style.FILL : Paint.Style.STROKE); p.setStrokeWidth(w);
                if (one) g.drawCircle(x, y, k, p); else g.drawRoundRect(x - k, y - k, x + k, y + k, dp(3), dp(3), p);
                p.setStyle(Paint.Style.FILL);
                if (on && one) g.drawCircle(x, y, k * .55f, p);
                if (on && !one) { p.setColor(-1); p.setStyle(Paint.Style.STROKE); g.drawLines(new float[] { x - k * .5f, y, x - k * .1f, y + k * .4f, x - k * .1f, y + k * .4f, x + k * .55f, y - k * .4f }, p); }
            }
        };
        // a line that leads somewhere has nothing to mark
        if (is != null) { marks.add(m::invalidate); r.addView(m, new LinearLayout.LayoutParams(dp(40), dp(40))); }
        r.setContentDescription(name);
        r.setOnClickListener(v -> { set.run(); for (Runnable q : marks) q.run(); });
        l.addView(r);
    }

    /** Something that moves all the time at the same speed: whoever looks at it sees the difference. */
    private class Track extends View implements Choreographer.FrameCallback {
        final Paint p = new Paint(1);
        long at;
        Track() { super(Atur.this); }
        @Override protected void onAttachedToWindow() { super.onAttachedToWindow(); Choreographer.getInstance().postFrameCallback(this); }
        @Override protected void onDetachedFromWindow() { super.onDetachedFromWindow(); Choreographer.getInstance().removeFrameCallback(this); }
        @Override protected void onWindowVisibilityChanged(int v) { super.onWindowVisibilityChanged(v); Choreographer.getInstance().removeFrameCallback(this); if (v == VISIBLE) Choreographer.getInstance().postFrameCallback(this); }
        @Override public void doFrame(long t) { at = t; invalidate(); if (getWindowVisibility() == VISIBLE) Choreographer.getInstance().postFrameCallback(this); }
        @Override protected void onDraw(Canvas c) {
            float l = dp(20), w = getWidth() - 2 * l, y = getHeight() / 2f, r = dp(11), way = w - 2 * r;
            p.setColor(0xffe4edfc); c.drawRoundRect(l, y - r, l + w, y + r, r, r, p);
            // there and back in four seconds
            float k = at / 1000000 % 4000 / 2000f, x = l + r + way * (k < 1 ? k : 2 - k);
            p.setColor(Browse.BLUE); c.drawCircle(x, y, r, p);
        }
    }
}
