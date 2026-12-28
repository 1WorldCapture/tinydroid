// Details of files and system calls that are easy to get wrong. 0, or the line that is wrong.
typedef unsigned long u64;
long syscall(long, ...), read(int, void *, u64), write(int, const void *, u64), pread64(int, void *, u64, long), lseek(int, long, int);
int open(const char *, int, ...), close(int), unlink(const char *), access(const char *, int), *__errno(void), truncate(const char *, long), fstat(int, void *), fstatat(int, const char *, void *, int), snprintf(char *, u64, const char *, ...);
#define OK(x) do { if (!(x)) return __LINE__; } while (0)
static long size(const char *p) { int f = open(p, 0); long n = lseek(f, 0, 2); close(f); return n; }
/** `dir`: a folder of the app */
int Java_id_tinydroid_suite_Read_calls(void **env, void *cls, void *dir) {
    const char *d = ((const char *(*)(void *, void *, void *))((void **)*env)[169])(env, dir, 0); char a[300], b[300], t[16] = { 0 };
    snprintf(a, 300, "%s/read-a", d); snprintf(b, 300, "%s/read-b", d); unlink(a); unlink(b);
    // memory with a name: any name, also one with a slash in it, or a long one
    int m = syscall(279, "/jit/cache one", 0); OK(m >= 0); OK(write(m, "memory", 6) == 6); OK(pread64(m, t, 6, 0) == 6 && t[5] == 'y');
    char l[250]; for (int i = 0; i < 249; i++) l[i] = 'n'; l[249] = 0; int k = syscall(279, l, 0); OK(k >= 0); close(k);
    // what somebody has open, asked for by an empty name: it has no other
    long s[32] = { 0 }; OK(fstatat(m, "", s, 0x1000) == 0 && s[6] == 6); close(m);
    int f = open(a, 0102, 0600); OK(f >= 0); for (int i = 0; i < 1000; i++) OK(write(f, "12345678", 8) == 8);
    // a hole is zeros, or it is said that there can be none
    long r = syscall(47, f, 3, 0L, 4096L); OK(pread64(f, t, 8, 0) == 8); OK(r == 0 ? t[0] == 0 : *__errno() == 95 && t[0] == '1');
    OK(syscall(47, f, 0, 0L, 9000L) == 0 && size(a) == 9000); close(f);
    OK(truncate(a, 10) == 0 && size(a) == 10); OK(truncate(b, 10) == -1 && *__errno() == 2);
    // not over somebody else
    f = open(b, 0102, 0600); OK(write(f, "other", 5) == 5); close(f);
    OK(syscall(276, -100, a, -100, b, 1) == -1 && *__errno() == 17); OK(size(b) == 5 && size(a) == 10);
    unlink(b); OK(syscall(276, -100, a, -100, b, 1) == 0 && size(b) == 10 && access(a, 0) == -1);
    unlink(b); return 0;
}
