#!/bin/bash
# Idle battery drain test.
#   ./idle-test.sh start          install on the phone, then unplug the cable
#   ./idle-test.sh results LOGDIR   after plugging the cable back in: fetch and analyse
#   ./idle-test.sh try LOGDIR    15-second script check with the cable plugged in
set -e
cd "$(dirname "$0")"; H=/data/local/tmp/idle
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
install(){
  s=$(root "cat $H/status 2>/dev/null" || true)
  [ "$s" = running ] && { echo "The test is still running on the phone."; exit 1; }
  root "[ -f $H/pid ] && grep -q idle-device /proc/\$(cat $H/pid)/cmdline 2>/dev/null && kill \$(cat $H/pid); rm -rf $H; mkdir -p $H; chmod 777 $H" || true
  adb push device/idle-device.sh $H/ >/dev/null
  root "setsid nohup sh $H/idle-device.sh $1 >/dev/null 2>$H/stderr.txt </dev/null &"
  sleep 2; echo "status on the phone: $(root "cat $H/status")"
}
results(){
  [ -n "$1" ] || { echo "Usage: $0 results LOGDIR"; exit 1; }
  for i in 1 2 3 4 5 6 7 8 9 10; do s=$(root "cat $H/status"); [ "$s" = finished ] && break; sleep 2; done
  [ "$s" = finished ] || { echo "Not finished, status: $s"; exit 1; }
  mkdir -p "$1"
  for f in samples.txt before.ws after.ws before.sus after.sus before.rpm after.rpm before.irq after.irq dmesg.txt stderr.txt; do root "cat $H/$f" > "$1/$f"; done
  adb shell dumpsys batterystats > "$1/batterystats.txt"
  python3 -I idle-report.py "$1" | tee "$1/summary.txt"
}
case $1 in
  start) install "" ;;
  results) results "$2" ;;
  try) install 15; sleep 16; results "$2" ;;
  *) sed -n 2,5p "$0" ;;
esac
