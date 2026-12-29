#!/bin/bash
# Full automatic test on the phone, about 25 minutes a round: ./full.sh start [rounds=3] [gap minutes=60] | status | stop | results LOGDIR
cd "$(dirname "$0")"; F=/data/local/tmp/full; K=../../X00P-4.9/device; root(){ timeout 60 adb shell "su -c '$1'" </dev/null | tr -d '\r'; }
case $1 in
 start) n=${2:-3}; g=${3:-60}; [[ $n$g =~ ^[0-9]+$ ]] || { sed -n 2p "$0"; exit 1; }
  [ "$(root 'id -u')" = 0 ] || { echo "no root for the shell"; exit 1; }; [ "$(root "cat $F/status 2>/dev/null")" = running ] && { echo "already running"; exit 1; }
  adb shell locksettings verify </dev/null | grep -q successfully || { echo "remove the PIN first, the test cannot unlock the phone"; exit 1; }
  S=(full-device.sh auto-device.sh auto2-device.sh wifi-device.sh $K/network-device.sh $K/sd-device.sh $K/cpu-device.sh); for f in "${S[@]}"; do sh -n $f || exit 1; done
  root "rm -rf $F; mkdir -p $F; chmod 777 $F"; adb push "${S[@]}" hw/HwTest.jar $F/ >/dev/null 2>&1 || { echo "copy failed"; exit 1; }
  root "chmod 755 $F; chmod 644 $F/HwTest.jar; setsid sh $F/full-device.sh $n $g </dev/null >/dev/null 2>$F/errors.txt & echo \$! > $F/pid"; sleep 4; root "cat $F/status $F/progress.txt" ;;
 status) root "cat $F/status $F/progress.txt $F/errors.txt" ;;
 stop) root "kill -TERM -- -\$(cat $F/pid); sleep 3; cat $F/status" ;;
 results) mkdir -p "${2:?log folder}"; root "tar -C $F -cf /data/local/tmp/full.tar . ; chmod 644 /data/local/tmp/full.tar"; adb pull /data/local/tmp/full.tar "$2/" >/dev/null && tar -C "$2" -xf "$2/full.tar" && rm "$2/full.tar"; root "rm -f /data/local/tmp/full.tar"; python3 -I report.py "$2" ;;
 *) sed -n 2p "$0" ;;
esac
