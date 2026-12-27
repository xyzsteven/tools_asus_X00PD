#!/bin/bash
# Boot an image from RAM, then check touch, LED and micro SD: ./boot-check.sh IMAGE LOGDIR
cd "$(dirname "$0")"; I=$1; O=${2:?Usage: ./boot-check.sh IMAGE LOGDIR}; mkdir -p "$O"; S=$(adb get-serialno) || exit 1
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
irq(){ adb shell "grep gt9xx /proc/interrupts" | tr -d '\r' | awk '{for(i=2;i<=9;i++)s+=$i; print s}'; }
./boot-ram.sh "$S" "$I" "$O" 2>&1 | sed "s/$S/<serial>/g" | grep -E "COMPLETED|FAILED|FELL BACK|error: [^n]"
adb shell uname -r | grep -q '^4\.9' || { echo "FAILED: not a 4.9 kernel"; exit 1; }
root 'L=$(grep -l pm8937_l10 /sys/class/regulator/*/name); L=${L%/name}
for i in 1 2 3 4 5; do input keyevent SLEEP; sleep 2; a=$(cat $L/state); input keyevent WAKEUP; sleep 2; echo "screen $i: L10 off=$a on=$(cat $L/state) $(/data/local/tmp/tpread 1 | tail -1)"; done
ls -d /sys/class/leds/green'
old=$(adb shell settings get global stay_on_while_plugged_in | tr -d '\r'); trap 'adb shell settings put global stay_on_while_plugged_in $old' EXIT
adb shell settings put global stay_on_while_plugged_in 2; adb shell input keyevent WAKEUP
for i in $(seq 20); do root "grep -c /mnt/media_rw/ /proc/mounts" | grep -qv '^0' && break; sleep 2; done
a=$(irq); ./sd-test.sh "$O/sd" | grep -vE "^IOS|pushed"
for i in $(seq 15); do b=$(irq); [ $((b-a)) -gt 60 ] && break; sleep 2; done
echo "touch interrupts while waiting for a swipe: $((b-a)) $([ $((b-a)) -gt 60 ] && echo '(TOUCHED)' || echo '(no swipe yet)')"
adb shell dmesg | tr -d '\r' > "$O/dmesg-final.txt"
echo "kernel warnings: $(grep -cE 'WARNING:|BUG:|Unable to handle|data txfr|tuning exec|mmc[01]: Timeout|clock scale|EXT4-fs error|I/O error' "$O/dmesg-final.txt")"
root 'for m in 0 1; do echo "mmc$m: clock scaling=$(cat /sys/class/mmc_host/mmc$m/clk_scaling/enable) error=$(grep -vc ":[[:space:]]*0$" /sys/kernel/debug/mmc$m/err_stats)"; done'
