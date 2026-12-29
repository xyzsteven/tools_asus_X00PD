#!/system/bin/sh
# Runs on the phone (root), without the computer: ROUNDS times every automatic test, GAP minutes of idle in between. No camera, calls or vibration.
B=/data/local/tmp; F=$B/full; R=$1; G=$2
log(){ echo "$(date '+%F %T') battery=$(cat /sys/class/power_supply/battery/capacity) battery_temp=$(($(cat /sys/class/power_supply/battery/temp)/10))C selinux=$(getenforce) $*" >> $F/progress.txt; }
trap 'rm -rf $B/auto $B/auto2 $B/wifi; echo full > /sys/power/wake_unlock; [ "$(cat $F/status)" = finished ] || echo stopped > $F/status' EXIT; trap 'exit 1' TERM INT HUP
hw(){ timeout $1 su 1000 -c "CLASSPATH=$F/HwTest.jar app_process / HwTest $2" 2>&1; }
echo running > $F/status; log "start kernel=$(uname -r) rom=$(getprop ro.nad.version)"; r=1
while [ $r -le $R ]; do
 [ $(cat /sys/class/power_supply/battery/capacity) -ge 25 ] || { log "round $r skipped, battery below 25%"; break; }
 O=$F/round-$r; mkdir -p $O; rm -rf $B/auto $B/auto2 $B/wifi; mkdir -p $B/auto $B/auto2; cp $F/network-device.sh $F/sd-device.sh $B/auto/; cp $F/cpu-device.sh $B/auto2/
 log "round $r apps, network, micro SD, storage"; sh $F/auto-device.sh 2> $B/auto/errors.txt
 log "round $r screen, video, compiler, CPU, RAM"; sh $F/auto2-device.sh 2> $B/auto2/errors.txt
 log "round $r Wi-Fi 20 times"; sh $F/wifi-device.sh 20 2>/dev/null
 echo full > /sys/power/wake_lock; log "round $r sensors, sound, GPS"; input keyevent WAKEUP; hw 90 sensors > $O/sensors.txt; hw 30 audio > $O/sound.txt; hw 90 "gps 60" > $O/gps.txt; input keyevent SLEEP
 logcat -b all -d -v threadtime > $O/logcat-end.txt; ls /data/tombstones /data/anr > $O/traces.txt
 for d in auto auto2 wifi; do mkdir -p $O/$d; cp $B/$d/*.txt $O/$d/; done; echo full > /sys/power/wake_unlock; log "round $r done"; sync
 [ $r -lt $R ] && { e=$(($(date +%s)+G*60)); while [ $(date +%s) -lt $e ]; do sleep 30; done; }; r=$((r+1)); done
log finished; echo finished > $F/status
