#!/bin/bash
# Measure the delay from the power key to the first touch: ./touch-latency.sh start [seconds] | results LOGDIR
cd "$(dirname "$0")"; H=/data/local/tmp
case $1 in
 start) adb push device/touch-latency-device.sh $H/ >/dev/null; adb shell "su -c 'setsid nohup sh $H/touch-latency-device.sh ${2:-900} >/dev/null 2>&1 </dev/null &'"; sleep 2; adb shell "su -c 'ps -A -o ARGS | grep -c \"[g]etevent -lt\"; ls $H/latency'" ;;
 results) mkdir -p "$2"; adb shell "su -c 'cat $H/latency/ev.txt'" | tr -d '\r' > "$2/ev.txt"; adb shell "su -c dmesg" | tr -d '\r' | grep -E "Resume by fb|Esd started" > "$2/dmesg.txt"
  python3 -I - "$2" <<'P'
import re,sys
d=sys.argv[1]; ev=[]
for l in open(d+"/ev.txt"):
    m=re.match(r"\[\s*([\d.]+)\].*?(KEY_POWER|BTN_TOUCH|ABS_MT_TRACKING_ID)\s+(\S+)",l)
    if m: ev.append((float(m[1]),m[2],m[3]))
k=[float(re.match(r"\[\s*([\d.]+)",l)[1]) for l in open(d+"/dmesg.txt") if "Resume" in l]
s=[float(re.match(r"\[\s*([\d.]+)",l)[1]) for l in open(d+"/dmesg.txt") if "Esd started" in l]
down=[t for t,n,v in ev if n=="ABS_MT_TRACKING_ID" and v!="ffffffff"]
p=[t for t,n,v in ev if n=="KEY_POWER" and v=="DOWN"]
print("events:",len(ev),"screen-ons:",len(k))
for r in k:
    a=[x for x in p if 0<=r-x<2]; e=[x for x in s if x>r][:1]; t=[x for x in down if x>r][:1]
    if a or t: print(f"power->driver {r-a[-1]:.2f}s" if a else "no power key", f"| driver ready +{e[0]-r:.2f}s" if e else "", f"| first touch +{t[0]-r:.2f}s" if t else "")
P
 ;;
 *) sed -n 2p "$0";;
esac
