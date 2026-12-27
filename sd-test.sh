#!/bin/bash
# micro SD test: ./sd-test.sh LOGDIR  (about 3-4 minutes, keep USB connected)
cd "$(dirname "$0")"; O=${1:?Usage: ./sd-test.sh LOGDIR}; mkdir -p "$O"
adb push device/sd-device.sh /data/local/tmp/ >/dev/null || exit 1
t=$(adb shell cat /proc/uptime | cut -d. -f1)
adb shell "su -c 'sh /data/local/tmp/sd-device.sh'" 2>&1 | tr -d '\r' > "$O/sd.txt"
adb shell dmesg | tr -d '\r' > "$O/dmesg.txt"
grep -vE "^(BEFORE|AFTER)" "$O/sd.txt"
echo "--- error counters that increased"
diff <(sed -n 's/^BEFORE //p' "$O/sd.txt") <(sed -n 's/^AFTER //p' "$O/sd.txt") | grep '^>' || echo "none"
echo "--- kernel messages about the card during the test"
grep -E "mmc1|mmcblk1|FAT-fs" "$O/dmesg.txt" | grep -v avc | tail -15 | cut -c1-120
grep -q "^ERRORS: 0$" "$O/sd.txt" && echo "RESULT: PASS" || echo "RESULT: FAIL"
