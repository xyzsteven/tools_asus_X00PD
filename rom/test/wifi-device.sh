#!/system/bin/sh
# Runs on the phone (root): switch Wi-Fi off and on N times (default 20) with the screen kept on; keep the log of every slow or failed attempt.
D=/data/local/tmp/wifi; mkdir -p $D; p0=$(settings get global stay_on_while_plugged_in); echo wifi > /sys/power/wake_lock; echo running > $D/status
trap 'svc wifi enable; settings put global stay_on_while_plugged_in $p0; echo wifi > /sys/power/wake_unlock; echo finished > $D/status' EXIT; trap 'exit 1' TERM INT HUP
# The lock screen turns the display off after 10 s, and Android then stops its quick scans.
svc power stayon true; input keyevent WAKEUP
i=1; while [ $i -le ${1:-20} ]; do input keyevent WAKEUP; svc wifi disable; sleep 3; t="$(date '+%m-%d %H:%M:%S').000"; svc wifi enable; n=0
 while [ $n -lt 45 ] && ! ip addr show wlan0 2>/dev/null | grep -q "inet "; do sleep 1; n=$((n+1)); done
 [ $n -lt 45 ] && r=${n}s || r=FAILED; echo "$i $r $(dumpsys power 2>/dev/null | grep mWakefulness=)" >> $D/result.txt; [ $n -lt 15 ] || logcat -b all -d -v threadtime -t "$t" > $D/slow-$i.txt; sleep 2; i=$((i+1)); done
