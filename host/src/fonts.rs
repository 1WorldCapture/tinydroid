//! Letters of other scripts come from the fonts of this computer, as the image would be ten times as large with them.
//! A font is mapped when a text needs it, and only what is looked at is read.
use std::collections::HashMap;
use std::path::PathBuf;

/// For each script what may be there, the best first: Windows, then Linux. `name.ttc:2` is the third font of a collection.
const FONTS: &[(&str, &[&str])] = &[
    ("han", &["msyh.ttc", "msyh.ttf", "simsun.ttc", "msjh.ttc", "NotoSansCJK-Regular.ttc:2", "NotoSansCJKsc-Regular.otf", "NotoSansSC-Regular.otf", "NotoSansSC-Regular.ttf", "SourceHanSansSC-Regular.otf", "wqy-microhei.ttc", "wqy-zenhei.ttc", "DroidSansFallbackFull.ttf", "DroidSansFallback.ttf", "YuGothR.ttc", "msgothic.ttc", "ipag.ttf", "fonts-japanese-gothic.ttf"]),
    ("kana", &["YuGothR.ttc", "YuGothM.ttc", "meiryo.ttc", "msgothic.ttc", "NotoSansCJK-Regular.ttc", "NotoSansCJKjp-Regular.otf", "NotoSansJP-Regular.otf", "NotoSansJP-Regular.ttf", "ipag.ttf", "ipagp.ttf", "fonts-japanese-gothic.ttf", "TakaoPGothic.ttf", "wqy-microhei.ttc", "wqy-zenhei.ttc", "DroidSansFallbackFull.ttf", "msyh.ttc"]),
    ("hangul", &["malgun.ttf", "gulim.ttc", "NotoSansCJK-Regular.ttc:1", "NotoSansCJKkr-Regular.otf", "NotoSansKR-Regular.otf", "NotoSansKR-Regular.ttf", "NanumGothic.ttf", "UnDotum.ttf", "wqy-microhei.ttc", "DroidSansFallbackFull.ttf"]),
    ("emoji", &["seguiemj.ttf", "NotoColorEmoji.ttf", "NotoColorEmoji-Regular.ttf"]),
    ("arabic", &["segoeui.ttf", "arial.ttf", "tahoma.ttf", "NotoNaskhArabicUI-Regular.ttf", "NotoNaskhArabic-Regular.ttf", "NotoSansArabicUI-Regular.ttf", "NotoSansArabic-Regular.ttf", "DejaVuSans.ttf", "FreeSerif.ttf"]),
    ("hebrew", &["segoeui.ttf", "arial.ttf", "tahoma.ttf", "NotoSansHebrew-Regular.ttf", "DejaVuSans.ttf", "FreeSans.ttf", "FreeSerif.ttf"]),
    ("thai", &["LeelawUI.ttf", "leelawad.ttf", "tahoma.ttf", "NotoSansThaiUI-Regular.ttf", "NotoSansThai-Regular.ttf", "NotoSansThaiLooped-Regular.ttf", "Loma.otf", "Loma.ttf", "Garuda.otf", "FreeSerif.ttf"]),
    ("lao", &["LeelawUI.ttf", "NotoSansLaoUI-Regular.ttf", "NotoSansLao-Regular.ttf", "DejaVuSans.ttf"]),
    ("khmer", &["LeelawUI.ttf", "KhmerUI.ttf", "NotoSansKhmerUI-Regular.ttf", "NotoSansKhmer-Regular.ttf", "KhmerOS.ttf"]),
    ("myanmar", &["mmrtext.ttf", "NotoSansMyanmarUI-Regular.ttf", "NotoSansMyanmar-Regular.ttf", "Padauk-Regular.ttf"]),
    ("ethiopic", &["ebrima.ttf", "nyala.ttf", "NotoSansEthiopic-Regular.ttf", "FreeSerif.ttf"]),
    ("devanagari", &["Nirmala.ttc", "Nirmala.ttf", "mangal.ttf", "NotoSansDevanagariUI-Regular.ttf", "NotoSansDevanagari-Regular.ttf", "Lohit-Devanagari.ttf", "FreeSans.ttf", "FreeSerif.ttf"]),
    ("bengali", &["Nirmala.ttc", "Nirmala.ttf", "vrinda.ttf", "NotoSansBengaliUI-Regular.ttf", "NotoSansBengali-Regular.ttf", "Lohit-Bengali.ttf", "FreeSans.ttf", "FreeSerif.ttf"]),
    ("gurmukhi", &["Nirmala.ttc", "Nirmala.ttf", "raavi.ttf", "NotoSansGurmukhiUI-Regular.ttf", "NotoSansGurmukhi-Regular.ttf", "Lohit-Gurmukhi.ttf", "FreeSans.ttf"]),
    ("gujarati", &["Nirmala.ttc", "Nirmala.ttf", "shruti.ttf", "NotoSansGujaratiUI-Regular.ttf", "NotoSansGujarati-Regular.ttf", "Lohit-Gujarati.ttf", "FreeSans.ttf"]),
    ("oriya", &["Nirmala.ttc", "Nirmala.ttf", "kalinga.ttf", "NotoSansOriyaUI-Regular.ttf", "NotoSansOriya-Regular.ttf", "Lohit-Odia.ttf", "FreeSans.ttf"]),
    ("tamil", &["Nirmala.ttc", "Nirmala.ttf", "latha.ttf", "NotoSansTamilUI-Regular.ttf", "NotoSansTamil-Regular.ttf", "Lohit-Tamil.ttf", "FreeSerif.ttf"]),
    ("telugu", &["Nirmala.ttc", "Nirmala.ttf", "gautami.ttf", "NotoSansTeluguUI-Regular.ttf", "NotoSansTelugu-Regular.ttf", "Lohit-Telugu.ttf"]),
    ("kannada", &["Nirmala.ttc", "Nirmala.ttf", "tunga.ttf", "NotoSansKannadaUI-Regular.ttf", "NotoSansKannada-Regular.ttf", "Lohit-Kannada.ttf"]),
    ("malayalam", &["Nirmala.ttc", "Nirmala.ttf", "kartika.ttf", "NotoSansMalayalamUI-Regular.ttf", "NotoSansMalayalam-Regular.ttf", "Lohit-Malayalam.ttf", "FreeSerif.ttf"]),
    ("sinhala", &["Nirmala.ttc", "Nirmala.ttf", "iskpota.ttf", "NotoSansSinhalaUI-Regular.ttf", "NotoSansSinhala-Regular.ttf", "FreeSerif.ttf"]),
    ("other", &["segoeui.ttf", "seguisym.ttf", "sylfaen.ttf", "DejaVuSans.ttf", "FreeSerif.ttf", "FreeSans.ttf", "unifont.otf", "unifont.ttf"]),
];

fn folders() -> Vec<PathBuf> {
    let e = |k: &str| std::env::var_os(k).map(PathBuf::from);
    #[cfg(windows)]
    let v = vec![e("WINDIR").or_else(|| e("SystemRoot")).unwrap_or_else(|| "C:\\Windows".into()).join("Fonts"), e("LOCALAPPDATA").unwrap_or_default().join("Microsoft\\Windows\\Fonts")];
    #[cfg(not(windows))]
    let v = {
        let home = e("HOME").unwrap_or_default();
        vec![home.join(".local/share/fonts"), home.join(".fonts"), "/usr/local/share/fonts".into(), "/usr/share/fonts".into(), "/usr/share/texmf/fonts/opentype/public".into(), "/run/host/fonts".into()]
    };
    v
}
/// What is in a folder, and is it a folder, too? Links lead to files, but not into other folders.
#[cfg(windows)]
fn inside(d: &std::path::Path) -> Vec<(String, bool)> { std::fs::read_dir(d).map_or(vec![], |r| r.flatten().filter_map(|f| Some((f.file_name().into_string().ok()?, f.file_type().is_ok_and(|t| t.is_dir())))).collect()) }
/// (Not with the C library: `names` says why.)
#[cfg(not(windows))]
fn inside(d: &std::path::Path) -> Vec<(String, bool)> {
    let font = |n: &str| [".ttf", ".ttc", ".otf"].iter().any(|e| n.ends_with(e));
    crate::os::fs::names(d.to_str().unwrap_or("")).unwrap_or_default().into_iter().map(|n| { let dir = !font(&n) && std::fs::symlink_metadata(d.join(&n)).is_ok_and(|m| m.is_dir()); (n, dir) }).collect()
}
/// The files in the folders for fonts, by their names in small letters
fn files() -> HashMap<String, PathBuf> {
    let mut m = HashMap::new();
    let mut todo: Vec<(PathBuf, u32)> = folders().into_iter().map(|p| (p, 0)).collect();
    while let Some((d, deep)) = todo.pop() {
        for (n, dir) in inside(&d) {
            let p = d.join(&n);
            if dir { if deep < 6 { todo.push((p, deep + 1)); } } else { m.entry(n.to_lowercase()).or_insert(p); }
        }
    }
    m
}
#[derive(Default)]
pub struct Fonts { files: Option<HashMap<String, PathBuf>>, open: HashMap<PathBuf, &'static [u8]> }
impl Fonts {
    pub fn find(&mut self, script: &str) -> Option<(&'static [u8], usize)> {
        if std::env::var_os("TINYDROID_NOFONTS").is_some() { return None; }
        let files = self.files.get_or_insert_with(files);
        for n in FONTS.iter().find(|f| f.0 == script)?.1 {
            let (n, i) = n.split_once(':').map_or((*n, 0), |(a, b)| (a, b.parse().unwrap_or(0)));
            let Some(p) = files.get(&n.to_lowercase()) else { continue };
            if let Some(d) = self.open.get(p) { return Some((d, i)); }
            let Some(p8) = p.to_str() else { continue };
            if let Ok(d) = crate::os::map(p8) { self.open.insert(p.clone(), d); return Some((d, i)); }
        }
        None
    }
}
