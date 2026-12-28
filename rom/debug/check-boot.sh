#!/bin/bash
# After a boot: save the logs to logs/NAME and summarize crashes and boot stages: debug/check-boot.sh NAME
L=$(cd "$(dirname "$0")/.." && pwd)/logs/${1:?name}; a() { timeout 30 adb "$@" </dev/null; }
[ "$(a get-state 2>/dev/null)" = device ] || { echo "phone is not connected: $(adb devices | sed -n 2p | awk '{print $2}')"; exit 1; }
mkdir -p $L; cd $L; a logcat -b all -d -v threadtime > logcat.txt & a logcat -b crash -d > crash.txt & a shell dmesg > dmesg.txt 2>&1 & wait
a shell 'uname -r; uptime; getprop ro.nad.version; echo "boot completed=$(getprop sys.boot_completed) data=$(getprop ro.crypto.state)"; grep " /data " /proc/mounts | cut -c1-40; pm list packages | grep -cE "vending|gms$|gsf"'
echo "== crash"; grep -a 'Process: ' crash.txt | sed 's/.*Process: //' | sort | uniq -c; echo "AndroidRuntime lines: $(grep -c AndroidRuntime crash.txt), last $(tail -1 crash.txt | cut -c1-14)"; a shell 'su -c "ls -l /data/anr /data/tombstones"' | grep -E 'anr_|tombstone_' | awk '{print $6,$7,$8}'; grep -aE 'Fatal signal|ANR in' logcat.txt | cut -c1-150 | head
echo "== boot"; grep -ahE 'sf_stop_bootanim|/data is tmpfs|/data prepared|cannot execve|ksud present|on_boot_completed|service.d' logcat.txt | cut -c1-120 | head -14
echo "== kernel"; grep -aE 'BUG:|WARNING:|Oops|Call trace' dmesg.txt logcat.txt | grep -a ' 0     0 ' | cut -c1-140 | head -5; wc -l logcat.txt crash.txt | head -2
