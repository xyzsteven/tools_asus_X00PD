"""Summarize idle-test.sh results: python3 idle-report.py LOGDIR"""
import re, sys
d = sys.argv[1]
def read(f): return open(f"{d}/{f}", errors="replace").read()
g = [list(map(float, l.split())) for l in read("samples.txt").splitlines() if len(l.split()) == 8]
a, b = g[0], g[-1]
duration = b[1] - a[1]                       # uptime: includes suspend
wake = (b[2] - a[2]) / 1e9             # monotonic: stops during suspend
used = (a[3] - b[3]) / 1000             # mAh
print(f"Duration       : {duration/60:.1f} min")
print(f"Suspended      : {100*(1-wake/duration):.1f}%  (awake {wake/60:.1f} min)")
print(f"Battery        : {a[4]:.0f}% -> {b[4]:.0f}%, used {used:.1f} mAh")
print(f"Drain          : {used/duration*3600:.1f} mA average, {used/duration*3600/3741*100:.2f}% per hour")
print(f"Temperature    : {a[6]/10:.1f} -> {b[6]/10:.1f} C")
print(f"Screen on      : {sum(r[7] > 0 for r in g[1:-1])} of {len(g[1:-1])} middle samples")
if duration < 1800: print("NOTE: under 30 minutes, the drain figure is not reliable yet.")

def sus(f): return {k: int(v) for k, v in re.findall(r"^(\w+): (\d+)$", read(f), re.M)}
x, y = sus("before.sus"), sus("after.sus")
print("\nSuspend        :", ", ".join(f"{k} +{y[k]-x.get(k,0)}" for k in y if y[k] != x.get(k, 0)) or "none")
m = re.search(r"last_failed_dev:\s*(\S+)", read("after.sus"))
if m and not m[1].startswith("last_"): print("Last failure   :", m[1])

def rpm(f):
    r, n = {}, None
    for l in read(f).splitlines():
        if ":" not in l: n = l.strip()
        elif n:
            k, v = l.strip().split(":", 1); r[n, k] = int(v, 16)
    return r
x, y = rpm("before.rpm"), rpm("after.rpm")
print("\nDeep sleep per processor (XO off):")
for n in dict.fromkeys(k[0] for k in y):
    s = y.get((n, "xo_accumulated_duration"), 0) - x.get((n, "xo_accumulated_duration"), 0)
    print(f"  {n:6} {s/19.2e6/60:7.1f} min, {y.get((n,'xo_count'),0)-x.get((n,'xo_count'),0)} times")

def ws(f):
    r = {}
    for l in read(f).splitlines()[1:]:
        c = [z.strip() for z in l.split("\t") if z.strip()]
        if len(c) >= 10:
            o = r.get(c[0], (0, 0, 0)); r[c[0]] = (o[0]+int(c[1]), o[1]+int(c[3]), o[2]+int(c[6]))
    return r
x, y = ws("before.ws"), ws("after.ws")
s = sorted(((y[n][2]-x.get(n,(0,0,0))[2], y[n][0]-x.get(n,(0,0,0))[0], y[n][1]-x.get(n,(0,0,0))[1], n) for n in y), reverse=True)
print("\nTop wakeup sources (seconds, times active, times woken):")
for t, c, w, n in s[:12]:
    if t > 0: print(f"  {t/1000:8.1f} {c:6} {w:5}  {n}")

def irq(f):
    r = {}
    for l in read(f).splitlines()[1:]:
        c = l.split(); v = []
        for z in c[1:9]:
            if not z.isdigit(): break
            v.append(int(z))
        if v: r[c[0] + " " + " ".join(c[1+len(v):])] = sum(v)
    return r
x, y = irq("before.irq"), irq("after.irq")
print("\nTop interrupts:")
for c, n in sorted(((y[n]-x.get(n, 0), n) for n in y), reverse=True)[:10]: print(f"  {c:8}  {n[:70]}")
w = [l for l in read("dmesg.txt").splitlines() if re.search(r"WARNING:|BUG:|Unable to handle|Some devices failed", l)]
print(f"\nKernel warnings in the log: {len(w)}")
for l in w[-6:]: print(" ", l[:110])
if read("stderr.txt").strip(): print("\nPhone script errors:", read("stderr.txt")[:400])
