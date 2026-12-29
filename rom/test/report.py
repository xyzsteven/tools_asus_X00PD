"""Summary of full.sh results: python3 -I report.py LOGDIR. No line for a test means its file is missing, which counts as FAILED."""
import collections, pathlib, re, sys


def rd(p):
    return p.read_text(errors="replace") if p.exists() else ""


def checks(d):
    """(name, passed or None for information only, detail) for one round."""
    a, b = d / "auto", d / "auto2"
    apps = [l for l in rd(a / "apps.txt").splitlines() if "not installed" not in l]
    ok = sum(bool(re.search(r" \d+ms alive$", l)) for l in apps)
    yield "apps opened", bool(apps) and ok == len(apps), f"{ok}/{len(apps)}"
    net = rd(a / "network.txt")
    w = re.findall(r"^wifi on \d+: (\S+)", net, re.M) + re.findall(r"^\d+ (\S+)", rd(d / "wifi/result.txt"), re.M)
    sec = [int(x[:-1]) for x in w if x != "FAILED"]
    yield "Wi-Fi off and on", len(sec) == len(w) == 25, f"{len(sec)}/{len(w)} connected, {sum(s < 15 for s in sec)} within 15 s, slowest {max(sec, default=0)} s"
    bt = re.findall(r"^bluetooth \d+: off (\S+) on (\S+)", net, re.M)
    good = sum("FAILED" not in x for x in bt)
    yield "Bluetooth off and on", good == len(bt) == 5, f"{good}/{len(bt)}"
    md = re.search(r"^mobile data: (.*)", net, re.M)
    yield "mobile data (needs a data plan)", None, md[1] if md else "not measured"
    m = re.search(r"^ERRORS: (\d+)", rd(a / "sd.txt"), re.M)
    yield "micro SD", bool(m) and m[1] == "0", m[0] if m else rd(a / "sd.txt")[-80:].strip() or "no result"
    m = re.search(r"errors=(\d+)", rd(a / "storage.txt"))
    yield "internal storage", bool(m) and m[1] == "0", m[0] if m else "no result"
    med = rd(b / "media.txt")
    yield "screen rotation", "cur=1440x720" in med and "cur=720x1440" in med, ""
    yield "LED", "red=255" in med and "green=255" in med, ""
    # "Janky" also counts frames that only waited one refresh in the queue; a visible stutter needs more than two refreshes (33 ms).
    m, j = re.search(r"99th percentile: (\d+)ms", med), re.search(r"Janky frames: .*", med)
    yield "scrolling", bool(m) and int(m[1]) <= 33, f"{m[0]}, {j[0]}" if m and j else "no result"
    m = re.search(r"recording (\d+) bytes", med)
    yield "video recording of the screen", bool(m) and int(m[1]) > 100000, m[0] if m else "no result"
    yield "video playback", "Status: ok" in med.split("== play video")[-1].split("== audio")[0] and "== play video" in med, ""
    comp = rd(b / "compile.txt").splitlines()
    yield "app compiler", bool(comp) and all(l.endswith("Success") for l in comp), f"{sum(l.endswith('Success') for l in comp)}/{len(comp)}"
    cpu = rd(b / "cpu.txt")
    n = dict(re.findall(r"^checksums (\w+): (\d+)", cpu, re.M))
    yield "CPU and RAM", n.get("bad") == "0" and int(n.get("ok", 0)) > 0 and "failed=0, online=0-7" in cpu and "RAM: 288" in cpu, f"{n.get('ok', 0)} right, {n.get('bad', '?')} wrong"
    for t in re.findall(r"^temperature (.*)", cpu, re.M):
        yield "temperature in C", None, t
    sen = rd(d / "sensors.txt").splitlines()
    sen = [l for l in sen if " | " in l]
    dead = [l.split(" | ")[0] for l in sen if l.startswith("NOT STARTED") or (" | continuous | " in l and "events=0" in l)]
    yield "sensors", bool(sen) and not dead, f"{len(sen)} sensors" + (f", failed: {', '.join(dead)}" if dead else "")
    s = dict(re.findall(r"^(silence|tone): .*tone1kHz=([\d.]+)", rd(d / "sound.txt"), re.M))
    yield "speaker and microphone", len(s) == 2 and float(s["tone"]) > 5 * float(s["silence"]) and float(s["tone"]) > 3, f"1 kHz tone {s.get('silence', '?')} -> {s.get('tone', '?')}"
    g = re.search(r"satellites heard=.*", rd(d / "gps.txt"))
    yield "GPS", None, g[0] if g else "no result"
    cr = sorted(set(re.findall(r"\bProcess: ([\w.:]+)|>>> (\S+) <<<", rd(a / "crash.txt") + rd(b / "crash.txt"), re.M)))
    cr = [x or y for x, y in cr]
    yield "no app crash", (a / "crash.txt").exists() and (b / "crash.txt").exists() and not cr, ", ".join(cr)
    yield "no freeze", (d / "logcat-end.txt").exists() and not any("ANR in " in rd(p) for p in d.glob("**/logcat*.txt")), ""
    ker = rd(a / "dmesg.txt") + rd(b / "dmesg.txt")
    bad = re.findall(r"(?:BUG:|Oops|Call trace).*", ker)
    yield "no kernel error", bool(ker) and not bad, bad[0][:80] if bad else ""


def denials(d):
    c = collections.Counter()
    for l in {l for p in d.glob("**/*.txt") if p.name.startswith(("logcat", "dmesg")) for l in rd(p).splitlines() if re.search(r"avc: +denied", l)}:
        f = [re.search(p, l) for p in (r"scontext=u:\w+:(\w+)", r"\{ ?([^}]*?) ?\}", r"tcontext=u:\w+:(\w+)", r"tclass=(\w+)", r"property=(\S+)")]
        c[" ".join(m[1] for m in f if m)] += 1
    return c


def main(top):
    print(rd(top / "progress.txt").strip(), "\n")
    rounds = sorted(top.glob("round-*"), key=lambda p: int(p.name[6:]))
    total = failed = 0
    for d in rounds:
        print(f"== {d.name}")
        for name, ok, detail in checks(d):
            total += ok is not None
            failed += ok is False
            print(f"{'info  ' if ok is None else 'ok    ' if ok else 'FAILED'} {name}{': ' + detail if detail else ''}")
    print(f"\n{len(rounds)} rounds, {total} checks, {failed} failed")
    print("\nBlocked by SELinux (test tools excluded):")
    for k, n in denials(top).most_common():
        if not k.startswith("shell "):
            print(f"{n:5} {k}")
    return failed or not rounds


if __name__ == "__main__":
    sys.exit(bool(main(pathlib.Path(sys.argv[1]))))
