/* Read GT917D registers over /dev/i2c-3 (read-only, no libc): tpread SECONDS
 * tpread SECONDS map: find changing registers in 0x8B00-0xC4FF (raw sensor data).
 * Prints every change of status 0x814E (bit7 = data ready, bit0-3 = finger count). */
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long ul;
struct msg { u16 addr, flags, len; u8 *buf; }; struct rdwr { struct msg *m; unsigned n; };
static long sc(long n, long a, long b, long c, long d) {
	register long x8 asm("x8") = n, x0 asm("x0") = a, x1 asm("x1") = b, x2 asm("x2") = c, x3 asm("x3") = d;
	asm volatile("svc 0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3) : "memory", "cc"); return x0; }
static char o[256]; static int p;
static void s(const char *t) { while (*t) o[p++] = *t++; }
static void h(u8 v) { o[p++] = "0123456789abcdef"[v >> 4]; o[p++] = "0123456789abcdef"[v & 15]; }
static void d(ul v) { char t[20]; int i = 0; do t[i++] = '0' + v % 10; while (v /= 10); while (i) o[p++] = t[--i]; }
static void fl(void) { o[p++] = '\n'; sc(64, 1, (long)o, p, 0); p = 0; }
static long rd(int fd, u16 reg, u8 *b, int n) {
	u8 r[2] = { reg >> 8, reg & 255 }; struct msg m[2] = { { 0x5d, 0, 2, r }, { 0x5d, 1, n, b } };
	struct rdwr x = { m, 2 }; return sc(29, fd, 0x0707, (long)&x, 0); }
__attribute__((used)) void run(long *sp) {
	ul sec = 0, i; char *a = sp[0] > 1 ? (char *)sp[2] : "10"; while (*a) sec = sec * 10 + *a++ - '0';
	int fd = sc(56, -100, (long)"/dev/i2c-3", 2, 0); u8 b[10], c[4], old = 0x55; long r, errs = 0, ready = 0;
	if (fd < 0) { s("open failed"); fl(); sc(94, 1, 0, 0, 0); }
	r = rd(fd, 0x8140, b, 6); s("id r="); d(r < 0 ? -r : r); s(" "); for (i = 0; i < 6; i++) h(b[i]); fl();
	if (sp[0] > 2) { /* min/max per 64-byte block */
		static u8 mn[0x3a00], mx[0x3a00], t[64]; long a0[2], a1[2]; int k, j, n = 0, e = 0;
		for (k = 0; k < 0x3a00; k++) mn[k] = 255;
		sc(113, 1, (long)a0, 0, 0);
		do { for (k = 0; k < 0x3a00; k += 64) { if (rd(fd, 0x8b00 + k, t, 64) != 2) { e++; continue; }
				for (j = 0; j < 64; j++) { if (t[j] < mn[k + j]) mn[k + j] = t[j]; if (t[j] > mx[k + j]) mx[k + j] = t[j]; } }
			n++; sc(113, 1, (long)a1, 0, 0); } while (a1[0] - a0[0] < (long)sec);
		s("round="); d(n); s(" error="); d(e); fl();
		for (k = 0; k < 0x3a00; k += 64) { int c1 = 0, nz = 0, big = 0; for (j = 0; j < 64; j++) { int w = mx[k + j] - mn[k + j]; c1 += w > 0; big += w > 20; nz += mx[k + j] != 0; }
			if (nz) { s("0x"); h((0x8b00 + k) >> 8); h((0x8b00 + k) & 255); s(" nonzero="); d(nz); s(" changed="); d(c1); s(" large="); d(big); s(" sample="); for (j = 0; j < 8; j++) h(mx[k + j]); fl(); } }
		sc(94, 0, 0, 0, 0); }
	for (i = 0; i < sec * 50; i++) {
		long ts[2] = { 0, 20000000 }, now[2];
		if (rd(fd, 0x814E, b, 9) != 2) errs++;
		else { if (b[0] & 0x80) ready++;
			if (b[0] != old) { sc(113, 1, (long)now, 0, 0); rd(fd, 0x8040, c, 2); s("t="); d(now[0]); s("."); d(now[1] / 100000000);
				s(" 814e="); h(b[0]); s(" points="); for (int k = 1; k < 9; k++) h(b[k]); s(" 8040="); h(c[0]); h(c[1]); fl(); old = b[0]; } }
		sc(101, (long)ts, 0, 0, 0); }
	s("reads="); d(sec * 50); s(" ready="); d(ready); s(" error="); d(errs); fl(); sc(94, 0, 0, 0, 0); }
asm(".globl _start\n_start: mov x0, sp\n b run");
