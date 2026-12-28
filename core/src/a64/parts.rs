//! Smaller parts of libandroid, liblog and libcamera2ndk: which fonts there are, comparing configurations, messages with a structure, how warm the device is. There is no
//! camera; who asks for a list gets an empty one, and who wants one all the same gets an error, and never a pointer that leads nowhere.
use super::hle::*;
use super::proc::*;
use crate::fw::res::Config;
use crate::vm::*;

const NONE: u64 = 4096;
/// ACAMERA_ERROR_INVALID_PARAMETER, AMEDIA_ERROR_UNSUPPORTED
const NO_CAMERA: u64 = -10001i32 as u32 as u64;
const UNSUPPORTED: u64 = -10002i32 as u32 as u64;
struct Font { path: std::ffi::CString, weight: u16, italic: bool }
/// The fonts of the device by their names, and which one comes next
type Fonts = (Vec<(String, u16, bool)>, usize);
struct Matcher { weight: u16, italic: bool }
fn of<T>(h: u64) -> &'static mut T { unsafe { &mut *(h as usize as *mut T) } }
fn done<T>(h: u64) -> NRes { if h != 0 && h != NONE { unsafe { drop(Box::from_raw(h as usize as *mut T)); } } Ok(0) }
fn fonts(vm: &mut Vm) -> Vec<(String, u16, bool)> {
    let mut l = vm.ext.files.fs.list("/system/fonts").unwrap_or_default();
    l.sort();
    l.into_iter().filter(|n| n.ends_with(".ttf") || n.ends_with(".otf") || n.ends_with(".ttc")).map(|n| {
        let w = [("Thin", 100), ("Light", 300), ("Medium", 500), ("Bold", 700), ("Black", 900)].iter().find(|x| n.contains(x.0)).map_or(400, |x| x.1);
        let i = n.contains("Italic");
        (n, w, i)
    }).collect()
}
fn font(f: &(String, u16, bool)) -> u64 { crate::handle(Font { path: std::ffi::CString::new(format!("/system/fonts/{}", f.0)).unwrap_or_default(), weight: f.1, italic: f.2 }) }
/// In what two configurations differ, a bit for each part (ACONFIGURATION_MCC and so on)
fn differ(a: &Config, b: &Config) -> u32 {
    let l = [a.mcc != b.mcc, a.mnc != b.mnc, (a.lang, a.country, a.script, a.variant) != (b.lang, b.country, b.script, b.variant), a.touch != b.touch, a.kbd != b.kbd, a.iflags != b.iflags, a.nav != b.nav, a.orient != b.orient, a.density != b.density,
        (a.sw, a.sh, a.wdp, a.hdp) != (b.sw, b.sh, b.wdp, b.hdp), a.sdk != b.sdk, a.layout & 0x3f != b.layout & 0x3f, a.uimode != b.uimode, a.smallest != b.smallest, a.layout & 0xc0 != b.layout & 0xc0, a.layout2 & 3 != b.layout2 & 3];
    l.iter().enumerate().map(|(i, d)| (*d as u32) << i).sum()
}

pub fn functions(r: &mut dyn Table) {
    macro_rules! x { ($c:ident, $i:expr) => { $c.cpu.x[$i] } }
    // ---- fonts ----
    r.f("ASystemFontIterator_open", |vm, _| { let l = fonts(vm); Ok(crate::handle::<Fonts>((l, 0))) });
    r.f("ASystemFontIterator_close", |_, c| done::<Fonts>(x!(c, 0)));
    r.f("ASystemFontIterator_next", |_, c| { if x!(c, 0) == 0 { return Ok(0); } let l = of::<Fonts>(x!(c, 0)); l.1 += 1; Ok(l.0.get(l.1 - 1).map_or(0, font)) });
    r.f("AFont_close", |_, c| done::<Font>(x!(c, 0)));
    r.f("AFont_getFontFilePath", |_, c| Ok(of::<Font>(x!(c, 0)).path.as_ptr() as usize as u64));
    r.f("AFont_getWeight", |_, c| Ok(of::<Font>(x!(c, 0)).weight as u64));
    r.f("AFont_isItalic", |_, c| Ok(of::<Font>(x!(c, 0)).italic as u64));
    for n in ["AFont_getLocale", "AFont_getCollectionIndex", "AFont_getAxisCount", "AFont_getAxisTag", "AFont_getAxisValue"] { r.f(n, |_, _| Ok(0)); }
    r.f("AFontMatcher_create", |_, _| Ok(crate::handle(Matcher { weight: 400, italic: false })));
    r.f("AFontMatcher_destroy", |_, c| done::<Matcher>(x!(c, 0)));
    r.f("AFontMatcher_setStyle", |_, c| { *of::<Matcher>(x!(c, 0)) = Matcher { weight: x!(c, 1) as u16, italic: x!(c, 2) as u8 != 0 }; Ok(0) });
    for n in ["AFontMatcher_setLocales", "AFontMatcher_setFamilyVariant"] { r.f(n, |_, _| Ok(0)); }
    // (matcher, family, text, its length, for how much of it that font is)
    r.f("AFontMatcher_match", |vm, c| {
        let (m, name) = (of::<Matcher>(x!(c, 0)), if x!(c, 1) == 0 { String::new() } else { unsafe { cstr(x!(c, 1)) } });
        let begin = if name.contains("mono") { "DroidSansMono" } else if name.contains("serif") && !name.contains("sans") { "NotoSerif" } else { "Roboto" };
        let l = fonts(vm);
        if x!(c, 4) != 0 { w32(x!(c, 4), x!(c, 3) as u32); }
        Ok(l.iter().filter(|f| f.0.starts_with(begin)).min_by_key(|f| (f.2 != m.italic, f.1.abs_diff(m.weight))).or(l.first()).map_or(0, font))
    });

    // ---- configurations ----
    fn cfg(h: u64) -> &'static mut Config { of(h) }
    r.f("AConfiguration_setLanguage", |_, c| { cfg(x!(c, 0)).lang = if x!(c, 1) == 0 { [0; 2] } else { unsafe { *(x!(c, 1) as usize as *const [u8; 2]) } }; Ok(0) });
    r.f("AConfiguration_setCountry", |_, c| { cfg(x!(c, 0)).country = if x!(c, 1) == 0 { [0; 2] } else { unsafe { *(x!(c, 1) as usize as *const [u8; 2]) } }; Ok(0) });
    macro_rules! bits { ($($n:expr, $f:ident, $at:expr, $k:expr;)*) => { $(r.f($n, |_, c| { let v = x!(c, 1) as u8; let g = cfg(x!(c, 0)); g.$f = g.$f & !($k << $at) | (v & $k) << $at; Ok(0) });)* } }
    bits! { "AConfiguration_setKeysHidden", iflags, 0, 3; "AConfiguration_setNavHidden", iflags, 2, 3; "AConfiguration_setScreenSize", layout, 0, 15; "AConfiguration_setScreenLong", layout, 4, 3; "AConfiguration_setLayoutDirection", layout, 6, 3;
        "AConfiguration_setUiModeType", uimode, 0, 15; "AConfiguration_setUiModeNight", uimode, 4, 3; "AConfiguration_setScreenRound", layout2, 0, 3; }
    r.f("AConfiguration_diff", |_, c| Ok(differ(cfg(x!(c, 0)), cfg(x!(c, 1))) as u64));
    r.f("AConfiguration_match", |_, c| Ok(cfg(x!(c, 0)).matches(cfg(x!(c, 1))) as u64));
    // (the first one, the second one, what is wanted or null)
    r.f("AConfiguration_isBetterThan", |_, c| { let w = if x!(c, 2) == 0 { Config::default() } else { *cfg(x!(c, 2)) }; Ok(cfg(x!(c, 0)).better(cfg(x!(c, 1)), &w) as u64) });

    // ---- the log ----
    // {how large this is, which log, how important, tag, file, line, message}
    for n in ["__android_log_write_log_message", "__android_log_logd_logger", "__android_log_stderr_logger"] {
        r.f(n, |vm, c| { let p = x!(c, 0); let (t, m) = (r64(p + 16), r64(p + 40)); let (t, m) = unsafe { (if t == 0 { String::new() } else { cstr(t) }, cstr(m)) }; vm.log(r32(p + 12) as i32, &t, &m); Ok(0) });
    }
    // the one that is asked for when nobody has said anything is ANDROID_LOG_DEFAULT
    r.f("__android_log_set_minimum_priority", |vm, c| { let was = vm.proc().least; vm.proc().least = x!(c, 0) as i32; Ok(if was == 0 { 1 } else { was } as u64) });
    r.f("__android_log_get_minimum_priority", |vm, _| Ok(match vm.proc().least { 0 => 1, n => n } as u64));
    for n in ["__android_log_set_default_tag", "ATrace_isEnabled", "ATrace_beginSection", "ATrace_endSection", "ATrace_beginAsyncSection", "ATrace_endAsyncSection", "ATrace_setCounter"] { r.f(n, |_, _| Ok(0)); }

    // ---- the device ----
    r.f("AThermal_acquireManager", |_, _| Ok(NONE));
    for n in ["AThermal_releaseManager", "AThermal_getCurrentThermalStatus", "AThermal_registerThermalStatusListener", "AThermal_unregisterThermalStatusListener", "ANativeWindow_setFrameRate", "ANativeWindow_tryAllocateBuffers", "android_setprocnetwork", "android_setsocknetwork"] { r.f(n, |_, _| Ok(0)); }
    // there is one network: (network, name, service, hints, answer)
    r.f("android_getaddrinfofornetwork", |vm, c| {
        let to = sym(vm, "getaddrinfo")?;
        let first = x!(c, 1);
        for i in 1..4 { x!(c, i) = x!(c, i + 1); }
        c.tail = x!(c, 30);
        x!(c, 30) = to;
        Ok(first)
    });
    r.f("AMediaExtractor_setDataSourceCustom", |_, _| Ok(UNSUPPORTED));

    // ---- cameras ----
    r.f("ACameraManager_create", |_, _| Ok(NONE));
    for n in ["ACameraManager_delete", "ACameraManager_deleteCameraIdList", "ACameraManager_registerAvailabilityCallback", "ACameraManager_unregisterAvailabilityCallback", "ACameraManager_registerExtendedAvailabilityCallback", "ACameraManager_unregisterExtendedAvailabilityCallback", "ACameraMetadata_free"] { r.f(n, |_, _| Ok(0)); }
    // {how many, their names}
    r.f("ACameraManager_getCameraIdList", |_, c| { static EMPTY: [u64; 3] = [0; 3]; w64(x!(c, 1), &EMPTY as *const _ as usize as u64); Ok(0) });
    r.f("ACameraManager_getCameraCharacteristics", |_, c| { w64(x!(c, 2), 0); Ok(NO_CAMERA) });
    r.f("ACameraManager_openCamera", |_, c| { w64(x!(c, 3), 0); Ok(NO_CAMERA) });
    r.f("ACaptureSessionOutputContainer_create", |_, c| { w64(x!(c, 0), 0); Ok(NO_CAMERA) });
    for n in ["ACaptureSessionOutput_create", "ACaptureSessionSharedOutput_create", "ACameraOutputTarget_create"] { r.f(n, |_, c| { w64(x!(c, 1), 0); Ok(NO_CAMERA) }); }
}
