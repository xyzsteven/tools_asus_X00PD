#!/usr/bin/env bash
# Boot an image from RAM (nothing is flashed) and watch it: boot-ram.sh SERIAL IMAGE LOGDIR
S=$1; I=$2; D=$3; cd "$(dirname "$0")"; adb -s $S reboot bootloader
for i in $(seq 30); do fastboot devices | grep -q $S && break; sleep 1; done; fastboot devices | grep -q $S || { echo "fastboot did not appear"; exit 1; }
echo "$(date +%T) boot $I"; timeout 30 fastboot -s $S boot "$I" || exit 1
prev=; got=; for i in $(seq 85); do st=$(adb get-state 2>&1 | tail -1); u=$(lsusb | grep -iE "05c6|18d1|0b05" | cut -c24-); x="$st | $u"; [ "$x" != "$prev" ] && echo "$(date +%T) $x"; prev=$x
 if [ "$st" = device ]; then v=$(timeout 4 adb shell uname -r | tr -d '\r'); [ -z "$got" ] && { got=1; echo "kernel=$v"; timeout 10 adb shell dmesg > $D/dmesg-early.txt; }
  case $v in 3.18*) echo "FELL BACK TO 3.18"; timeout 15 adb exec-out cat /sys/fs/pstore/console-ramoops > $D/ramoops.txt; break;; esac
  [ "$(timeout 4 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && { echo "$(date +%T) BOOT COMPLETED on $v"; break; }; fi; sleep 1; done
timeout 10 adb shell dmesg > $D/dmesg.txt; timeout 10 adb shell 'cat /proc/uptime; getprop init.svc.bootanim'; ls -l $D
