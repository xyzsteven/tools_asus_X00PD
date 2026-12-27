#!/usr/bin/env bash
# Check for eMMC hangs on 4.9: emmc-test.sh LOGDIR [seconds]
set -eu; cd "$(dirname "$0")"; mkdir -p "$1"
adb push device/emmc-device.sh /data/local/tmp/ >/dev/null
timeout $(( ${2:-50} + 60 )) adb shell "su -c 'sh /data/local/tmp/emmc-device.sh ${2:-50}'" | tr -d '\r' | tee "$1/emmc-test.txt"
