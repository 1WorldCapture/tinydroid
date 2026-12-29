//! The claim of the device (crate::one) on macOS: a lock on /dev/null. The system has one of these for all users, nobody else has a use for a lock on it, nothing is ever written there, and
//! the lock goes when the process ends, however it ends. It belongs to the open file, so a process that replaces itself with the next app (`again`) hands it on.
use super::sock;
use crate::one::Claim;
use std::sync::atomic::*;

/// The same for ever: a version that looks elsewhere would run beside this one
const NODE: &str = "/dev/null";
/// It stays open for as long as this process is the device.
static HELD: AtomicI32 = AtomicI32::new(-1);
fn last() -> i32 { std::io::Error::last_os_error().raw_os_error().unwrap_or(5) }
fn which(m: std::io::Result<std::fs::Metadata>) -> Option<(u64, u64)> { use std::os::unix::fs::{FileTypeExt, MetadataExt}; m.ok().filter(|m| m.file_type().is_char_device()).map(|m| (m.dev(), m.rdev())) }
/// Is this open file the node?
fn is(s: i32) -> bool { let here = which(std::fs::metadata(NODE)); here.is_some() && which(std::fs::metadata(format!("/dev/fd/{s}"))) == here }
/// 0, or why not. Whoever has the lock already gets it again.
fn lock(s: i32) -> i32 { if unsafe { libc::flock(s, libc::LOCK_EX | libc::LOCK_NB) } == 0 { 0 } else { last() } }
fn open() -> i32 { unsafe { libc::open(c"/dev/null".as_ptr(), libc::O_RDWR | libc::O_CLOEXEC) } }
pub fn claim() -> Claim {
    let old = HELD.load(Ordering::Relaxed);
    if old >= 0 && is(old) && lock(old) == 0 { return Claim::New; }
    let s = open();
    let e = if s < 0 { last() } else { lock(s) };
    if e == 0 { HELD.store(s, Ordering::Relaxed); return Claim::New; }
    if s >= 0 { sock::close(s); }
    if e != libc::EWOULDBLOCK { return Claim::Unknown(format!("{NODE}: {}", std::io::Error::from_raw_os_error(e))); }
    // somebody has it: this process itself, if it has replaced itself. Then the lock comes with one of the files that were open all the time
    match (3..256).find(|s| is(*s) && lock(*s) == 0) { Some(s) => { sock::alone(s); HELD.store(s, Ordering::Relaxed); Claim::Heir } None => Claim::Taken }
}
/// This process is about to replace itself, and keeps it.
pub fn keep() { let s = HELD.load(Ordering::Relaxed); if s >= 0 && is(s) { super::inherit(s); } }
/// Is it still there, or here again? It can go away by mistake once, not twice.
pub fn look() -> bool {
    static LOST: AtomicBool = AtomicBool::new(false);
    let s = HELD.load(Ordering::Relaxed);
    s >= 0 && is(s) && lock(s) == 0 || !LOST.swap(true, Ordering::Relaxed) && matches!(claim(), Claim::New | Claim::Heir)
}
/// (macOS does not say whose a lock is)
pub fn whose() -> Option<i32> { None }
/// Has the device started this process, with this same program? Or has a program of an app that it has started: those may start others, too, and all of them up to the device are this
/// same program.
pub fn child() -> bool {
    let file = |p: i32| { let mut b = [0u8; 4096]; let n = unsafe { libc::proc_pidpath(p, b.as_mut_ptr() as *mut _, 4096) }; (n > 0).then(|| b[..n as usize].to_vec()) };
    let up = std::os::unix::process::parent_id() as i32;
    let s = open();
    let taken = s >= 0 && lock(s) == libc::EWOULDBLOCK;
    if s >= 0 { sock::close(s); }
    taken && file(up).is_some() && file(up) == file(std::process::id() as i32)
}

#[cfg(test)]
mod tests {
    /// Two open files on the node: only one of them gets the lock, and the other one gets it afterwards.
    #[test]
    fn one_at_a_time() {
        // (a device may run on this computer while the tests do)
        let (a, b) = (super::open(), super::open());
        if super::lock(a) != 0 { return; }
        assert_eq!((super::lock(b), super::lock(a), super::is(a)), (libc::EWOULDBLOCK, 0, true));
        super::sock::close(a);
        assert_eq!(super::lock(b), 0);
        super::sock::close(b);
    }
}
