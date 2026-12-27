#!/bin/bash
# Long unattended test: eMMC, micro SD, screen and touch controller.
#   ./soak-test.sh start [minutes]   run it (default: 180 minutes)
#   ./soak-test.sh status          show progress; ./soak-test.sh watch = keep showing it
#   ./soak-test.sh stop            stop it
#   ./soak-test.sh results LOGDIR    fetch and summarize the results
cd "$(dirname "$0")"; H=/data/local/tmp/soak
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
is_running(){ [ "$(root "grep -c soak-device /proc/\$(cat $H/pid 2>/dev/null)/cmdline 2>/dev/null")" = 1 ]; }
summarize(){ python3 -I - "$1" <<'P'
import re,sys
R=[dict(re.findall(r'(\w+)=(\S+)',l)) for l in open(sys.argv[1]) if 'round=' in l]
if not R: sys.exit("No round has finished yet.")
S=lambda k: sum(int(r[k]) for r in R)
io=[int(r['io_max'])/100 for r in R]; b=sorted(int(r['wake']) for r in R if r['wake'].isdigit())
print(f"rounds={len(R)} | data errors={S('bad')} | kernel problems={S('new_problems')}")
print(f"longest storage operation={max(io):.2f} s | rounds with a stall >=5 s={sum(x>=5 for x in io)}")
if b: print(f"screen on: median={b[len(b)//2]} ms, max={b[-1]} ms ({len(b)} times)")
print("highest temperature=%.1f C"%(max(int(r['temp']) for r in R)/10))
print("VERDICT:", "PASS" if S('bad')==S('new_problems')==0 and max(io)<5 else "PROBLEMS FOUND")
P
}
status(){ is_running && s=running || s="not running ($(root "cat $H/status 2>/dev/null"))"; echo "$(date +%T) status: $s | kernel $(adb shell uname -r | tr -d '\r')"; root "tail -5 $H/results.txt 2>/dev/null; tail -5 $H/problems.txt 2>/dev/null" | cut -c1-130; }
case $1 in
 start) is_running && { echo "Still running."; exit 1; }
  adb shell uname -r | grep -q '^4\.9' || { echo "Not a 4.9 kernel, aborting."; exit 1; }
  root "rm -rf $H; mkdir -p $H; chmod 777 $H"; adb push device/soak-device.sh $H/ >/dev/null || exit 1
  root "setsid nohup sh $H/soak-device.sh $(( ${2:-180} * 60 )) >/dev/null 2>$H/stderr.txt </dev/null &"; sleep 3; status ;;
 status) status ;;
 watch) while :; do clear; status; sleep 30; done ;;
 stop) is_running && root "kill \$(cat $H/pid)"; for i in $(seq 35); do is_running || break; sleep 2; done; status ;;
 results) O=${2:?Usage: ./soak-test.sh results LOGDIR}; mkdir -p "$O"
  for f in $(root "ls $H" | grep txt); do root "cat $H/$f" > "$O/$f"; done; root dmesg > "$O/dmesg-now.txt"; status | head -1; summarize "$O/results.txt" | tee "$O/summary.txt" ;;
 *) sed -n 2,6p "$0" ;;
esac
