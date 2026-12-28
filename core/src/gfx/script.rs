//! Scripts that are more than one letter behind the other: those that run from right to left, and Arabic, whose
//! letters change with their neighbours.

/// Is there anything in a text that needs more than one glyph behind the other?
pub fn special(t: &[u16]) -> bool { t.iter().any(|c| matches!(c, 0x590..=0x8ff | 0xfb1d..=0xfdff | 0xfe70..=0xfefc)) }
/// Sits on the letter before it
pub fn mark(c: u32) -> bool { matches!(crate::uchar::kind(c), 6 | 7) }
/// Does it run from right to left by itself? Digits run from left to right in every script.
fn way(c: u32) -> Option<bool> { match crate::uchar::way(c) { 1 | 2 => Some(true), 0 | 3 | 6 => Some(false), _ => None } }

/// Pieces of a text that run in one direction, in the order in which they are seen: (from, to, right to left).
/// `all`: somebody has cut the text already, and it all runs one way.
pub fn pieces(c: &[(u32, usize)], all: Option<bool>) -> Vec<(usize, usize, bool)> {
    if all == Some(true) { 
        // numbers in it still run from left to right
        return cut(c, true);
    }
    let first = c.iter().find_map(|x| match crate::uchar::way(x.0) { 1 | 2 => Some(true), 0 => Some(false), _ => None }) == Some(true);
    cut(c, all.is_none() && first)
}
fn cut(c: &[(u32, usize)], base: bool) -> Vec<(usize, usize, bool)> {
    // what has no direction of its own goes with its neighbours if they agree, and otherwise with the whole
    let mut d: Vec<Option<bool>> = c.iter().map(|x| way(x.0)).collect();
    for i in 1..d.len() { if mark(c[i].0) { d[i] = d[i - 1]; } }
    let mut i = 0;
    while i < d.len() {
        if d[i].is_some() { i += 1; continue; }
        let e = (i..d.len()).find(|k| d[*k].is_some()).unwrap_or(d.len());
        let (a, b) = (if i > 0 { d[i - 1] } else { Some(base) }, if e < d.len() { d[e] } else { Some(base) });
        let v = if a == b { a } else { Some(base) };
        d[i..e].fill(v);
        i = e;
    }
    let mut v: Vec<(usize, usize, bool)> = vec![];
    for (i, x) in d.iter().enumerate() { let x = x.unwrap(); match v.last_mut() { Some(l) if l.2 == x => l.1 = i + 1, _ => v.push((i, i + 1, x)) } }
    if base { v.reverse(); }
    v
}

/// The shape of each letter: 0 alone, 1 at the end, 2 at the beginning, 3 in the middle
pub fn forms(c: &[u32]) -> Vec<u8> {
    let k: Vec<u8> = c.iter().map(|c| crate::uchar::joins(*c)).collect();
    (0..c.len()).map(|i| {
        if k[i] == 0 || k[i] == 3 { return 0; }
        let before = (0..i).rev().find(|j| k[*j] != 3).map_or(false, |j| k[j] == 2);
        let after = k[i] == 2 && (i + 1..c.len()).find(|j| k[*j] != 3).map_or(false, |j| k[j] != 0);
        before as u8 | (after as u8) << 1
    }).collect()
}
/// Letters that have characters of their own for their shapes: the first of them, and how many there are
const SHAPES: &[(u16, u16, u8)] = &[
    (0x621, 0xfe80, 1), (0x622, 0xfe81, 2), (0x623, 0xfe83, 2), (0x624, 0xfe85, 2), (0x625, 0xfe87, 2), (0x626, 0xfe89, 4), (0x627, 0xfe8d, 2), (0x628, 0xfe8f, 4), (0x629, 0xfe93, 2), (0x62a, 0xfe95, 4), (0x62b, 0xfe99, 4), (0x62c, 0xfe9d, 4),
    (0x62d, 0xfea1, 4), (0x62e, 0xfea5, 4), (0x62f, 0xfea9, 2), (0x630, 0xfeab, 2), (0x631, 0xfead, 2), (0x632, 0xfeaf, 2), (0x633, 0xfeb1, 4), (0x634, 0xfeb5, 4), (0x635, 0xfeb9, 4), (0x636, 0xfebd, 4), (0x637, 0xfec1, 4), (0x638, 0xfec5, 4),
    (0x639, 0xfec9, 4), (0x63a, 0xfecd, 4), (0x641, 0xfed1, 4), (0x642, 0xfed5, 4), (0x643, 0xfed9, 4), (0x644, 0xfedd, 4), (0x645, 0xfee1, 4), (0x646, 0xfee5, 4), (0x647, 0xfee9, 4), (0x648, 0xfeed, 2), (0x649, 0xfeef, 2), (0x64a, 0xfef1, 4),
    (0x679, 0xfb66, 4), (0x67e, 0xfb56, 4), (0x686, 0xfb7a, 4), (0x688, 0xfb88, 2), (0x691, 0xfb8c, 2), (0x698, 0xfb8a, 2), (0x6a9, 0xfb8e, 4), (0x6af, 0xfb92, 4), (0x6ba, 0xfb9e, 2), (0x6be, 0xfbaa, 4), (0x6c1, 0xfba6, 4), (0x6cc, 0xfbfc, 4), (0x6d2, 0xfbae, 2)];
pub fn shape(c: u32, form: u8) -> Option<u32> { let i = SHAPES.binary_search_by_key(&c, |s| s.0 as u32).ok()?; let (_, f, n) = SHAPES[i]; (form < n).then_some(f as u32 + form as u32) }
/// Lam and an alef behind it are always written as one.
pub fn lam(alef: u32, form: u8) -> Option<u32> { let k = match alef { 0x622 => 0xfef5, 0x623 => 0xfef7, 0x625 => 0xfef9, 0x627 => 0xfefb, _ => return None }; Some(k + (form & 1) as u32) }

#[cfg(test)]
mod tests {
    use super::*;
    fn c(s: &str) -> Vec<u32> { s.chars().map(|c| c as u32).collect() }
    /// Needs a system image: TINYDROID_SYS=<image>
    fn known() -> bool { std::env::var("TINYDROID_SYS").map_or(false, |p| { crate::uchar::open(Box::leak(std::fs::read(p + "/apex/com.android.i18n/etc/icu/icudt66l.dat").unwrap().into_boxed_slice())); true }) }
    #[test]
    fn arabic() {
        if !known() { return; }
        // "salam": seen at the beginning, lam in the middle, alef at the end, meem alone
        assert_eq!(forms(&c("سلام")), [2, 3, 1, 0]);
        assert_eq!(forms(&c("بَب")), [2, 0, 1]);
        assert_eq!(shape(0x633, 2), Some(0xfeb3));
        assert_eq!(lam(0x627, 3), Some(0xfefc));
    }
    #[test]
    fn directions() {
        if !known() { return; }
        let p = |s: &str, a| pieces(&c(s).into_iter().map(|c| (c, 1)).collect::<Vec<_>>(), a);
        assert_eq!(p("abc", None), [(0, 3, false)]);
        assert_eq!(p("שלום 12", None), [(5, 7, false), (0, 5, true)]);
        assert_eq!(p("a שלום b", None), [(0, 2, false), (2, 6, true), (6, 8, false)]);
        assert_eq!(p("שלום", Some(true)), [(0, 4, true)]);
    }
}
