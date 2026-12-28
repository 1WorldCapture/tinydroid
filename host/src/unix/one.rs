//! The claim of the device (crate::one) on Linux: a socket that listens under a name which is no file. Two cannot have the same one, whoever they belong to, and the kernel lets go of it
//! when the last process that has it open ends. Nobody ever says anything there. What counts is not who has it open, that can be passed on, but which process the kernel names as the one
//! that has called for it to listen. A process that replaces itself with the next app (`again`) is still that one.
use super::sock;
use crate::one::Claim;
use std::sync::atomic::*;
use std::time::Duration;

/// The same for ever, whatever this program is called by then: versions with another name would run beside this one
const NAME: &[u8] = b"\0tinydroid";
/// The socket
static DOOR: AtomicI32 = AtomicI32::new(-1);
fn last() -> i32 { std::io::Error::last_os_error().raw_os_error().unwrap_or(5) }
fn open() -> i32 { unsafe { libc::socket(libc::AF_UNIX, libc::SOCK_STREAM | libc::SOCK_NONBLOCK | libc::SOCK_CLOEXEC, 0) } }
/// Its address, and how long that is
fn place() -> (libc::sockaddr_un, u32) {
    let mut a: libc::sockaddr_un = unsafe { std::mem::zeroed() };
    a.sun_family = libc::AF_UNIX as _;
    for (to, c) in a.sun_path.iter_mut().zip(NAME) { *to = *c as _; }
    (a, (std::mem::offset_of!(libc::sockaddr_un, sun_path) + NAME.len()) as u32)
}
/// The process that has called for this socket, or for the one at its other end, to listen
fn caller(s: i32) -> Result<i32, i32> {
    let mut c: libc::ucred = unsafe { std::mem::zeroed() };
    let mut n = std::mem::size_of_val(&c) as u32;
    if unsafe { libc::getsockopt(s, libc::SOL_SOCKET, libc::SO_PEERCRED, &mut c as *mut _ as *mut _, &mut n) } == 0 { Ok(c.pid) } else { Err(last()) }
}
/// The process that listens under the name, or why nobody can tell
fn who() -> Result<i32, i32> {
    let s = open();
    if s < 0 { return Err(last()); }
    let (a, n) = place();
    let r = if unsafe { libc::connect(s, &a as *const _ as *const _, n) } == 0 { caller(s) } else { Err(last()) };
    sock::close(s);
    r
}
/// Is this descriptor a socket that listens under the name?
fn named(s: i32) -> bool {
    let (want, len) = place();
    let mut a: libc::sockaddr_un = unsafe { std::mem::zeroed() };
    let (mut on, mut k, mut n) = (0i32, 4u32, std::mem::size_of_val(&a) as u32);
    unsafe { libc::getsockopt(s, libc::SOL_SOCKET, libc::SO_ACCEPTCONN, &mut on as *mut _ as *mut _, &mut k) == 0 && on != 0 && libc::getsockname(s, &mut a as *mut _ as *mut _, &mut n) == 0 && n == len && a.sun_family == want.sun_family && a.sun_path[..NAME.len()] == want.sun_path[..NAME.len()] }
}
/// Whoever has asked who listens here has got his answer by that, and is in the way of those who come after him.
pub fn empty() {
    let d = DOOR.load(Ordering::Relaxed);
    if !named(d) { return; }
    for _ in 0..10_000 { let s = unsafe { libc::accept4(d, std::ptr::null_mut(), std::ptr::null_mut(), libc::SOCK_CLOEXEC) }; if s < 0 { return; } sock::close(s); }
}
/// Is it this process that listens? If not even the kernel can tell for a second, it is not.
fn mine() -> bool {
    let me = std::process::id() as i32;
    for k in 0..100 {
        if k > 0 { std::thread::sleep(Duration::from_millis(10)); }
        empty();
        match who() {
            Ok(p) => return p == me,
            // an app has so many files open that there is no room for a question: what the socket itself says has to do this time
            Err(libc::EMFILE | libc::ENFILE | libc::ENOBUFS | libc::ENOMEM) => { let d = DOOR.load(Ordering::Relaxed); return named(d) && caller(d) == Ok(me); }
            // others ask, too, and stand in a queue
            Err(libc::EAGAIN) => {}
            Err(_) => return false,
        }
    }
    false
}
pub fn claim() -> Claim {
    // it is open already if this process has replaced itself. It may also come from somebody who has it and starts others with it: they are not the ones who listen
    for s in std::fs::read_dir("/proc/self/fd").into_iter().flatten().flatten().filter_map(|e| e.file_name().to_str()?.parse().ok()).filter(|s| named(*s)).collect::<Vec<i32>>() {
        DOOR.store(s, Ordering::Relaxed);
        sock::alone(s);
        // (somebody else may have made it, and to be waited at)
        unsafe { libc::fcntl(s, libc::F_SETFL, libc::O_NONBLOCK); }
        if mine() { return Claim::Heir; }
        sock::close(s);
    }
    let s = open();
    let (a, n) = place();
    if s >= 0 && unsafe { libc::bind(s, &a as *const _ as *const _, n) == 0 && libc::listen(s, i32::MAX) == 0 } { DOOR.store(s, Ordering::Relaxed); return Claim::New; }
    let e = last();
    if s >= 0 { sock::close(s); }
    if e == libc::EADDRINUSE { Claim::Taken } else { Claim::Unknown(std::io::Error::from_raw_os_error(e)) }
}
/// This process is about to replace itself, and keeps it.
pub fn keep() { let d = DOOR.load(Ordering::Relaxed); if named(d) { super::inherit(d); } }
/// Is it still there, or here again? It can go away by mistake once, not twice.
pub fn look() -> bool { static LOST: AtomicBool = AtomicBool::new(false); mine() || !LOST.swap(true, Ordering::Relaxed) && matches!(claim(), Claim::New | Claim::Heir) }
/// Has the device started this process, with this same program? Or has a program of an app that it has started: those may start others, too, and all of them up to the device are this
/// same program. A device whose apps have started many of them at once needs a moment for all who ask.
pub fn child() -> bool {
    use std::os::unix::fs::MetadataExt;
    let file = |p: &str| std::fs::metadata(format!("/proc/{p}/exe")).map(|m| (m.dev(), m.ino())).ok();
    // (behind its name, in which anything may stand)
    let parent = |p: i32| std::fs::read_to_string(format!("/proc/{p}/stat")).ok()?.rsplit_once(") ")?.1.split(' ').nth(1)?.parse::<i32>().ok();
    let Some(me) = file("self") else { return false };
    let up: Vec<i32> = std::iter::successors(Some(std::os::unix::process::parent_id() as i32), |p| parent(*p)).take_while(|p| file(&p.to_string()) == Some(me)).collect();
    !up.is_empty() && (0..100).any(|k| { if k > 0 { std::thread::sleep(Duration::from_millis(10)); } who().is_ok_and(|p| up.contains(&p)) })
}
