#!/bin/bash
# Repeated screen off/on test: ./screen-test.sh start [minutes] | status | stop | results LOGDIR
cd "$(dirname "$0")"; H=/data/local/tmp/screen
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
is_running(){ [ "$(root "grep -c screen-device /proc/\$(cat $H/pid 2>/dev/null)/cmdline 2>/dev/null")" = 1 ]; }
status(){ is_running && s=running || s="not running ($(root "cat $H/status 2>/dev/null"))"; echo "$(date +%T) $s | $(adb shell uname -r | tr -d '\r')"; root "tail -3 $H/results.txt; dmesg | grep -E \"Watchdog:|working abnormally|scanning stalled\" | tail -8"; }
case $1 in
 start) is_running && { echo "Still running."; exit 1; }
  root "rm -rf $H; mkdir -p $H; chmod 777 $H"; adb push device/screen-device.sh $H/ >/dev/null || exit 1
  root "setsid nohup sh $H/screen-device.sh $(( ${2:-60} * 60 )) >/dev/null 2>$H/stderr.txt </dev/null &"; sleep 20; status ;;
 status) status ;;
 stop) is_running && root "kill \$(cat $H/pid)"; for i in $(seq 25); do is_running || break; sleep 2; done; status ;;
 results) O=${2:?Usage: ./screen-test.sh results LOGDIR}; mkdir -p "$O"
  for f in $(root "ls $H" | grep txt); do root "cat $H/$f" > "$O/$f"; done; status; tail -1 "$O/results.txt" ;;
 *) sed -n 2p "$0" ;;
esac
