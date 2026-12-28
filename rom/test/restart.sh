#!/bin/bash
# Automatic reboot test through KernelSU service.d: ./restart.sh start [times] | status | stop | results LOGDIR
cd "$(dirname "$0")"; H=/data/local/tmp/restart-test; M=/data/adb/service.d/restart-test.sh; root() { adb shell "su -c '$1'" </dev/null | tr -d '\r'; }
case $1 in
 start) n=${2:-5}; root "rm -rf $H; mkdir -p $H /data/adb/service.d; chmod 777 $H"; T=$(mktemp); sed "s/-ge 5 /-ge $n /" restart-device.sh > $T; sh -n $T && grep -q -- "-ge $n " $T || exit 1
  adb push $T $H/restart-device.sh >/dev/null 2>&1; rm $T; root "echo 0 > $H/count; echo true > $H/restore.sh; echo restart > $H/status; cp $H/restart-device.sh $M; chmod 755 $M; ls -l $M; sync"; adb reboot </dev/null; date +%T ;;
 status) root "cat $H/status $H/count $H/restart.txt; ls /data/adb/service.d" ;;
 stop) root "rm -f $M"; root "ls /data/adb/service.d" ;;
 results) mkdir -p "$2"; for f in $(root "ls $H" | grep txt); do root "cat $H/$f" > "$2/$f"; done; root "rm -rf $H; rm -f $M; rmdir /data/adb/service.d"; cat "$2/restart.txt" ;;
 *) sed -n 2p "$0" ;;
esac
