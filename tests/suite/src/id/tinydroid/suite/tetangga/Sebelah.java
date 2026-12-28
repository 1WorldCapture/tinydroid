package id.tinydroid.suite.tetangga;

import id.tinydroid.suite.Tabel;

/** In another package than what it extends: it does not override what only that package sees. */
public class Sebelah extends Tabel.Dasar {
    public int own() { return 2; }
    protected int shared() { return 20; }
}
