// Parts follow ICU (Unicode License), see NOTICE
//! What countries, languages and scripts are called. The names lie in ICU's data file, which the image has
//! anyway; this reads its bundles in place. Codes that do not change with the language are written down here.
use crate::vm::*;

/// ISO 3166: two letters, three letters, currency
const COUNTRIES: &str = "ADANDEUR AEAREAED AFAFGAFN AGATGXCD AIAIAXCD ALALBALL AMARMAMD AOAGOAOA AQATA--- ARARGARS ASASMUSD ATAUTEUR AUAUSAUD AWABWAWG AXALAEUR AZAZEAZN BABIHBAM BBBRBBBD BDBGDBDT BEBELEUR BFBFAXOF BGBGREUR BHBHRBHD BIBDIBIF BJBENXOF BLBLMEUR BMBMUBMD BNBRNBND BOBOLBOB BQBESUSD BRBRABRL BSBHSBSD BTBTNBTN BVBVTNOK BWBWABWP BYBLRBYN BZBLZBZD CACANCAD CCCCKAUD CDCODCDF CFCAFXAF CGCOGXAF CHCHECHF CICIVXOF CKCOKNZD CLCHLCLP CMCMRXAF CNCHNCNY COCOLCOP CRCRICRC CUCUBCUP CVCPVCVE CWCUWXCG CXCXRAUD CYCYPEUR CZCZECZK DEDEUEUR DJDJIDJF DKDNKDKK DMDMAXCD DODOMDOP DZDZADZD ECECUUSD EEESTEUR EGEGYEGP EHESHMAD ERERIERN ESESPEUR ETETHETB FIFINEUR FJFJIFJD FKFLKFKP FMFSMUSD FOFRODKK FRFRAEUR GAGABXAF GBGBRGBP GDGRDXCD GEGEOGEL GFGUFEUR GGGGYGBP GHGHAGHS GIGIBGIP GLGRLDKK GMGMBGMD GNGINGNF GPGLPEUR GQGNQXAF GRGRCEUR GSSGSGBP GTGTMGTQ GUGUMUSD GWGNBXOF GYGUYGYD HKHKGHKD HMHMDAUD HNHNDHNL HRHRVEUR HTHTIHTG HUHUNHUF IDIDNIDR IEIRLEUR ILISRILS IMIMNGBP ININDINR IOIOTUSD IQIRQIQD IRIRNIRR ISISLISK ITITAEUR JEJEYGBP JMJAMJMD JOJORJOD JPJPNJPY KEKENKES KGKGZKGS KHKHMKHR KIKIRAUD KMCOMKMF KNKNAXCD KPPRKKPW KRKORKRW KWKWTKWD KYCYMKYD KZKAZKZT LALAOLAK LBLBNLBP LCLCAXCD LILIECHF LKLKALKR LRLBRLRD LSLSOLSL LTLTUEUR LULUXEUR LVLVAEUR LYLBYLYD MAMARMAD MCMCOEUR MDMDAMDL MEMNEEUR MFMAFEUR MGMDGMGA MHMHLUSD MKMKDMKD MLMLIXOF MMMMRMMK MNMNGMNT MOMACMOP MPMNPUSD MQMTQEUR MRMRTMRU MSMSRXCD MTMLTEUR MUMUSMUR MVMDVMVR MWMWIMWK MXMEXMXN MYMYSMYR MZMOZMZN NANAMNAD NCNCLXPF NENERXOF NFNFKAUD NGNGANGN NINICNIO NLNLDEUR NONORNOK NPNPLNPR NRNRUAUD NUNIUNZD NZNZLNZD OMOMNOMR PAPANPAB PEPERPEN PFPYFXPF PGPNGPGK PHPHLPHP PKPAKPKR PLPOLPLN PMSPMEUR PNPCNNZD PRPRIUSD PSPSEILS PTPRTEUR PWPLWUSD PYPRYPYG QAQATQAR REREUEUR ROROURON RSSRBRSD RURUSRUB RWRWARWF SASAUSAR SBSLBSBD SCSYCSCR SDSDNSDG SESWESEK SGSGPSGD SHSHNSHP SISVNEUR SJSJMNOK SKSVKEUR SLSLESLE SMSMREUR SNSENXOF SOSOMSOS SRSURSRD SSSSDSSP STSTPSTN SVSLVSVC SXSXMXCG SYSYRSYP SZSWZSZL TCTCAUSD TDTCDXAF TFATFEUR TGTGOXOF THTHATHB TJTJKTJS TKTKLNZD TLTLSUSD TMTKMTMT TNTUNTND TOTONTOP TRTURTRY TTTTOTTD TVTUVAUD TWTWNTWD TZTZATZS UAUKRUAH UGUGAUGX UMUMIUSD USUSAUSD UYURYUYU UZUZBUZS VAVATEUR VCVCTXCD VEVENVES VGVGBUSD VIVIRUSD VNVNMVND VUVUTVUV WFWLFXPF WSWSMWST YEYEMYER YTMYTEUR ZAZAFZAR ZMZMBZMW ZWZWEZWG";
/// The languages of ICU: two letters and the three that mean the same, or only three
const LANGUAGES: &str = "aaaar ababk ace ach ada ady aeave aeb afafr afh agq ain akaka akk akz ale aln alt amamh anarg ang anp arara arc arn aro arp arq ars arw ary arz asasm asa ase ast avava avk awa ayaym azaze babak bal ban bar bas bax bbc bbj bebel bej bem bew bez bfd bfq bgbul bgn bho bibis bik bin bjn bkm bla bmbam bnben bobod bpy bqi brbre bra brh brx bsbos bss bua bug bum byn byv cacat cad car cay cch ccp ceche ceb cgg chcha chb chg chk chm chn cho chp chr chy ckb cocos cop cps crcre crh csces csb cuchu cvchv cycym dadan dak dar dav dedeu del den dgr din dje doi dsb dtp dua dum dvdiv dyo dyu dzdzo dzg ebu eeewe efi egl egy eka elell elx eneng enm eoepo esspa esu etest eueus ewo ext fafas fan fat ffful fifin fil fit fjfij fofao fon frfra frc frm fro frp frr frs fur fyfry gagle gaa gag gan gay gba gbz gdgla gez gil glglg glk gmh gngrn goh gom gon gor got grb grc gsw guguj guc gur guz gvglv gwi hahau hai hak haw heheb hihin hif hil hit hmn hohmo hrhrv hsb hsn hthat huhun hup hyhye hzher iaina iba ibb idind ieile igibo iiiii ikipk ilo inh ioido isisl itita iuiku izh jajpn jam jbo jgo jmc jpr jrb jut jvjav kakat kaa kab kac kaj kam kaw kbd kbl kcg kde kea ken kfo kgkon kgp kha kho khq khw kikik kiu kjkua kkkaz kkj klkal kln kmkhm kmb knkan kokor koi kok kos kpe krkau krc kri krj krl kru kskas ksb ksf ksh kukur kum kut kvkom kwcor kykir lalat lad lag lah lam lbltz lez lfn lglug lilim lij liv lkt lmo lnlin lolao lol loz lrc ltlit ltg lulub lua lui lun luo lus luy lvlav lzh lzz mad maf mag mai mak man mas mde mdf mdh mdr men mer mfe mgmlg mga mgh mgo mhmah mimri mic min mis mkmkd mlmal mnmon mnc mni momol moh mos mrmar mrj msmsa mtmlt mua mul mus mwl mwr mwv mymya mye myv mzn nanau nan nap naq nbnob ndnde nds nenep new ngndo nia niu njo nlnld nmg nnnno nnh nonor nog non nov nqo nrnbl nso nus nvnav nwc nynya nym nyn nyo nzi ococi ojoji omorm orori ososs osa ota papan pag pal pam pap pau pcd pdc pdt peo pfl phn pipli plpol pms pnt pon prg pro pspus ptpor quque quc qug raj rap rar rgn rif rmroh rnrun roron rof rom rtm rurus rue rug rup rwkin rwk sasan sad sah sam saq sas sat saz sba sbp scsrd scn sco sdsnd sdc sdh sesme see seh sei sel ses sgsag sga sgs shi shn shu sisin sid skslk slslv sli sly smsmo sma smj smn sms snsna snk sosom sog sqsqi srsrp srn srr ssssw ssy stsot stq susun suk sus sux svswe swswa swb swc syc syr szl tatam tcy tetel tem teo ter tet tgtgk ththa titir tig tiv tktuk tkl tkr tltgl tlh tli tly tmh tntsn toton tog tpi trtur tru trv tstso tsd tsi tttat ttt tum tvl twtwi twq tytah tyv tzm udm uguig uga ukukr umb und ururd uzuzb vai veven vec vep vivie vls vmf vovol vot vro vun wawln wae wal war was wbp wowol wuu xal xhxho xmf xog yao yap yav ybb yiyid yoyor yrl yue zazha zap zbl zea zen zgh zhzho zuzul zun zxx zza";
/// Codes that are not in use any more. Java still says the first three for Indonesian, Hebrew and Yiddish
const OLD_LANGUAGES: &str = "inind iwheb jiyid jwjaw shsrp";
pub fn country(c: &str) -> Option<(&'static str, &'static str)> { COUNTRIES.split(' ').find(|x| &x[..2] == c).map(|x| (&x[2..5], &x[5..])) }
/// The three letters for two
fn language(l: &str) -> Option<&'static str> { LANGUAGES.split(' ').chain(OLD_LANGUAGES.split(' ')).find(|x| x.len() == 5 && &x[..2] == l).map(|x| &x[2..]) }

// ---- resource bundles ----
fn w16(d: &[u8], o: usize) -> Option<u32> { crate::mem::at(d, o, 2); Some(u16::from_le_bytes(d.get(o..o + 2)?.try_into().ok()?) as u32) }
fn w32(d: &[u8], o: usize) -> Option<u32> { crate::mem::at(d, o, 4); Some(u32::from_le_bytes(d.get(o..o + 4)?.try_into().ok()?)) }
/// Names are short.
fn cstr(d: &[u8], o: usize) -> Option<&[u8]> { let d = d.get(o..)?; let d = &d[..d.len().min(200)]; crate::mem::all(d); Some(&d[..d.iter().position(|c| *c == 0)?]) }
/// A piece of the data file by its name, such as "region/en.res"
pub fn item(d: &'static [u8], name: &str) -> Option<&'static [u8]> {
    let h = w16(d, 0)? as usize;
    let n = w32(d, h)? as usize;
    let at = |i: usize| -> Option<(&[u8], usize)> { let s = cstr(d, h + w32(d, h + 4 + i * 8)? as usize)?; Some((s.splitn(2, |c| *c == b'/').nth(1)?, h + w32(d, h + 8 + i * 8)? as usize)) };
    let (mut a, mut b) = (0, n);
    while a < b { let m = (a + b) / 2; let (s, o) = at(m)?; match s.cmp(name.as_bytes()) { std::cmp::Ordering::Equal => return d.get(o..), std::cmp::Ordering::Less => a = m + 1, _ => b = m } }
    None
}
/// `d` from its first word on; `keys`: where its own keys end; `units`: where the strings of 16 bits begin
#[derive(Clone, Copy)]
struct Bundle { d: &'static [u8], keys: usize, units: usize, limit: u32, limit16: u32, pool: Option<(&'static [u8], usize, usize)> }
impl Bundle {
    fn open(dat: &'static [u8], dir: &str, name: &str) -> Option<Bundle> {
        let f = item(dat, &format!("{dir}{name}.res"))?;
        let d = f.get(w16(f, 0)? as usize..)?;
        let n = w32(d, 4)? & 255;
        let top = w32(d, 8)? as usize * 4;
        let att = if n > 5 { w32(d, 24)? } else { 0 };
        let mut b = Bundle { d, keys: if top > 4 + n as usize * 4 { top } else { 0 }, units: top, limit: w32(d, 4)? >> 8 | (att & 0xf000) << 12, limit16: att >> 16, pool: None };
        if att & 4 != 0 && name != "pool" { let p = Bundle::open(dat, dir, "pool")?; b.pool = Some((p.d, 4 + (w32(p.d, 4)? & 255) as usize * 4, p.units)); }
        Some(b)
    }
    fn key(&self, o: u32, wide: bool) -> Option<&[u8]> {
        if wide { return if o & 1 << 31 == 0 { cstr(self.d, o as usize) } else { let p = self.pool?; cstr(p.0, p.1 + (o & 0x7fff_ffff) as usize) }; }
        if (o as usize) < self.keys { cstr(self.d, o as usize) } else { let p = self.pool?; cstr(p.0, p.1 + o as usize - self.keys) }
    }
    /// The entry of a table
    fn get(&self, r: u32, k: &str) -> Option<u32> {
        let o = (r & 0xfff_ffff) as usize;
        let find = |n: usize, key: &dyn Fn(usize) -> Option<u32>, wide: bool| -> Option<usize> { let (mut a, mut b) = (0, n); while a < b { let m = (a + b) / 2; match self.key(key(m)?, wide)?.cmp(k.as_bytes()) { std::cmp::Ordering::Equal => return Some(m), std::cmp::Ordering::Less => a = m + 1, _ => b = m } } None };
        match r >> 28 {
            2 if o != 0 => { let p = o * 4; let n = w16(self.d, p)? as usize; let i = find(n, &|i| w16(self.d, p + 2 + i * 2), false)?; w32(self.d, p + (1 + n + (!n & 1)) * 2 + i * 4) }
            4 if o != 0 => { let p = o * 4; let n = w32(self.d, p)? as usize; let i = find(n, &|i| w32(self.d, p + 4 + i * 4), true)?; w32(self.d, p + 4 + (n + i) * 4) }
            5 => { let p = self.units + o * 2; let n = w16(self.d, p)? as usize; let i = find(n, &|i| w16(self.d, p + 2 + i * 2), false)?; let v = w16(self.d, p + 2 + (n + i) * 2)?; Some(6 << 28 | if v < self.limit16 { v } else { v - self.limit16 + self.limit }) }
            _ => None,
        }
    }
    fn text(&self, r: u32) -> Option<String> {
        let o = r & 0xfff_ffff;
        let units = |d: &[u8], p: usize, n: usize| -> Option<String> { Some(String::from_utf16_lossy(&(0..n).map(|i| w16(d, p + i * 2).map(|x| x as u16)).collect::<Option<Vec<u16>>>()?)) };
        match r >> 28 {
            0 => { let p = o as usize * 4; units(self.d, p + 4, w32(self.d, p)? as usize) }
            6 => {
                let (d, p) = if o < self.limit { let p = self.pool?; (p.0, p.2 + o as usize * 2) } else { (self.d, self.units + (o - self.limit) as usize * 2) };
                // the length comes first, unless the text ends with a zero
                let f = w16(d, p)?;
                match f { 0xdc00..=0xdfee => units(d, p + 2, (f & 0x3ff) as usize), 0xdfef..=0xdffe => units(d, p + 4, ((f - 0xdfef) << 16 | w16(d, p + 2)?) as usize), 0xdfff => units(d, p + 6, (w16(d, p + 2)? << 16 | w16(d, p + 4)?) as usize), _ => { let mut n = 0; while w16(d, p + n * 2)? != 0 { n += 1; } units(d, p, n) } }
            }
            _ => None,
        }
    }
}
/// language, script and region of a tag such as in_ID, zh-Hant-TW or und-US
fn parts(t: &str) -> (String, String, String) {
    let mut p = t.split(['-', '_']);
    let l = match p.next().unwrap_or("").to_ascii_lowercase().as_str() { "in" => "id".into(), "iw" => "he".into(), "ji" => "yi".into(), "und" => String::new(), l => l.to_string() };
    let (mut s, mut r) = (String::new(), String::new());
    for x in p { if x.len() == 4 && x.bytes().all(|c| c.is_ascii_alphabetic()) && r.is_empty() && s.is_empty() { s = x[..1].to_ascii_uppercase() + &x[1..].to_ascii_lowercase(); } else if (x.len() == 2 || x.len() == 3 && x.bytes().all(|c| c.is_ascii_digit())) && r.is_empty() { r = x.to_ascii_uppercase(); } else if x.len() == 1 { break; } }
    (l, s, r)
}
/// ICU's data file
pub fn icu(vm: &mut Vm) -> Option<&'static [u8]> {
    thread_local! { static DAT: std::cell::Cell<Option<&'static [u8]>> = const { std::cell::Cell::new(None) }; }
    if DAT.get().is_none() { DAT.set(vm.ext.files.map_file("/apex/com.android.i18n/etc/icu/icudt66l.dat")); }
    DAT.get()
}
/// What something is called in the language of `target`, else in the first language that has a name for it.
fn called(vm: &mut Vm, target: &str, dir: &str, table: &str, key: &str) -> Option<String> {
    let f = icu(vm)?;
    let (l, _, r) = parts(target);
    for n in [format!("{l}_{r}"), l, "root".into(), "en".into()] { if let Some(b) = Bundle::open(f, dir, &n) { let t = w32(b.d, 0).and_then(|r| b.get(r, table)).and_then(|t| b.get(t, key)).and_then(|s| b.text(s)); if t.is_some() { return t; } } }
    None
}
pub fn register(n: &mut Nats) {
    n.class("Llibcore/icu/ICU;");
    n.n("getCurrencyCode", |vm, a| { let c = vm.str_get(a.r(0)); Ok(match country(&c) { Some((_, m)) if m != "---" => vm.str_new(m), _ => 0 } as u64) });
    n.n("getISO3Country", |vm, a| { let r = parts(&vm.str_get(a.r(0))).2; Ok(vm.str_new(country(&r).map_or("", |c| c.0)) as u64) });
    n.n("getISO3Language", |vm, a| { let l = parts(&vm.str_get(a.r(0))).0; let s = if l.len() == 3 { &l } else { language(&l).unwrap_or("") }; Ok(vm.str_new(s) as u64) });
    n.n("getISOCountriesNative", |vm, _| Ok(vm.arr_strs(&COUNTRIES.split(' ').map(|x| x[..2].to_string()).collect::<Vec<_>>()) as u64));
    n.n("getISOLanguagesNative", |vm, _| Ok(vm.arr_strs(&LANGUAGES.split(' ').map(|x| if x.len() == 5 { &x[..2] } else { x }.to_string()).collect::<Vec<_>>()) as u64));
    n.class("Lcom/android/icu/util/LocaleNative;");
    // (tag, language to say it in)
    n.n("getDisplayCountryNative", |vm, a| { let r = parts(&vm.str_get(a.r(0))).2; if r.is_empty() { return Ok(vm.str_new("") as u64); } let t = vm.str_get(a.r(1)); let s = called(vm, &t, "region/", "Countries", &r).unwrap_or(r); Ok(vm.str_new(&s) as u64) });
    n.n("getDisplayLanguageNative", |vm, a| { let l = parts(&vm.str_get(a.r(0))).0; if l.is_empty() { return Ok(vm.str_new("") as u64); } let t = vm.str_get(a.r(1)); let s = called(vm, &t, "lang/", "Languages", &l).unwrap_or(l); Ok(vm.str_new(&s) as u64) });
    n.n("getDisplayScriptNative", |vm, a| { let c = parts(&vm.str_get(a.r(0))).1; if c.is_empty() { return Ok(vm.str_new("") as u64); } let t = vm.str_get(a.r(1)); let s = called(vm, &t, "lang/", "Scripts", &c).unwrap_or(c); Ok(vm.str_new(&s) as u64) });
}
#[cfg(test)]
mod tests {
    use super::*;
    /// Needs a system image: TINYDROID_SYS=<image>
    #[test]
    fn bundles() {
        let Ok(p) = std::env::var("TINYDROID_SYS") else { return };
        let d: &'static [u8] = Box::leak(std::fs::read(p + "/apex/com.android.i18n/etc/icu/icudt66l.dat").unwrap().into_boxed_slice());
        let say = |n: &str, dir: &str, t: &str, k: &str| { let b = Bundle::open(d, dir, n)?; b.text(b.get(b.get(w32(b.d, 0)?, t)?, k)?) };
        for (n, dir, t, k, w) in [("en", "region/", "Countries", "US", "United States"), ("id", "region/", "Countries", "NL", "Belanda"), ("en", "lang/", "Languages", "ar", "Arabic"), ("id", "lang/", "Scripts", "Latn", "Latin")] { assert_eq!(say(n, dir, t, k).as_deref(), Some(w)); }
        assert_eq!(say("en", "region/", "Countries", "??"), None);
    }
    #[test]
    fn tags() {
        assert_eq!(parts("in_ID"), ("id".into(), "".into(), "ID".into()));
        assert_eq!(parts("zh-Hant-TW"), ("zh".into(), "Hant".into(), "TW".into()));
        assert_eq!(parts("und-US"), ("".into(), "".into(), "US".into()));
        assert_eq!(parts("es-419-u-nu-latn"), ("es".into(), "".into(), "419".into()));
        assert_eq!(country("ID"), Some(("IDN", "IDR")));
        assert!(COUNTRIES.split(' ').count() == 249 && COUNTRIES.split(' ').all(|c| c.len() == 8));
        assert!(LANGUAGES.split(' ').count() == 596 && LANGUAGES.split(' ').all(|l| l.len() == 5 || l.len() == 3));
        assert_eq!([language("id"), language("in"), language("de"), language("xx"), language("")], [Some("ind"), Some("ind"), Some("deu"), None, None]);
    }
}
