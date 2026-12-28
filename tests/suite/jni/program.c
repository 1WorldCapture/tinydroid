// needs: libc.so program
// A program of its own, not a library: what an app starts with ProcessBuilder.
typedef unsigned long u64;
long read(int, void *, u64), write(int, const void *, u64);
int snprintf(char *, u64, const char *, ...), strcmp(const char *, const char *), usleep(unsigned), pthread_create(long *, void *, void *(*)(void *), void *), pthread_join(long, void **), printf(const char *, ...);
char *getcwd(char *, u64), *getenv(const char *);
void *malloc(u64), free(void *), abort(void), __libc_init(void *, void *, int (*)(int, char **, char **), void *);
static void *half(void *x) { long n = 0; for (long i = 0; i < 1000000; i++) n += i ^ (long)x; return (void *)n; }
static int run(int n, char **a, char **e) {
    if (n > 1 && !strcmp(a[1], "salin")) { char *b = malloc(70000); long k, all = 0; while ((k = read(0, b, 70000)) > 0) { for (long i = 0; i < k; i++) b[i] ^= 1; for (long o = 0; o < k;) o += write(1, b + o, k - o); all += k; } free(b); char s[40]; write(2, s, snprintf(s, 40, "%ld", all)); return 0; }
    if (n > 1 && !strcmp(a[1], "jatuh")) abort();
    if (n > 1 && !strcmp(a[1], "tidur")) { write(1, "x", 1); for (;;) usleep(100000); }
    // much on the error output, whoever reads that
    if (n > 1 && !strcmp(a[1], "ribut")) { char b[1000]; for (int i = 0; i < 1000; i++) b[i] = 'e'; for (int i = 0; i < 400; i++) write(2, b, 1000); write(1, "sudah", 5); return 7; }
    long t[2]; void *r[2]; for (long i = 0; i < 2; i++) pthread_create(t + i, 0, half, (void *)i); for (int i = 0; i < 2; i++) pthread_join(t[i], r + i);
    char d[200]; printf("%d", n); for (int i = 1; i < n; i++) printf("[%s]", a[i]); printf(" %s %s %ld\n", getcwd(d, 200), getenv("NAMA"), (long)r[0] - (long)r[1]);
    return 42;
}
__attribute__((naked)) void _start(void) { __asm__("mov x0, sp\n b begin"); }
__attribute__((used)) void begin(void *args) { static void *none[4]; static struct { void *a, *b, *c; } s = { none, none, none }; __libc_init(args, 0, run, &s); }
