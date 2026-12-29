#!/system/bin/sh
# Started by KernelSU after a boot: record the result, then reboot again, 5 times in total. Removes itself at the end.
D=/data/local/tmp/restart-test; M=/data/adb/service.d/restart-test.sh
n=$(($(cat $D/count)+1)); echo $n > $D/count; [ $n -ge 5 ] && rm -f $M; sync
( i=0; while [ "$(getprop sys.boot_completed)" != 1 ] && [ $i -lt 300 ]; do sleep 1; i=$((i+1)); done
 read u x < /proc/uptime; sleep 90; logcat -b all -d > $D/boot-$n.txt; logcat -b crash -d > $D/boot-crash-$n.txt; ls /sys/fs/pstore > $D/boot-pstore-$n.txt
 dumpsys media.camera > $D/camera 2>/dev/null
 c=$(cat /sys/class/power_supply/battery/capacity)
 echo "$(date '+%F %T') boot=$n ready=${u}s crash=$(grep -c 'Process: ' $D/boot-crash-$n.txt) wifi=$(ip addr show wlan0 | grep -c 'inet ') cameras=$(sed -n 's/^Number of camera devices: //p' $D/camera) camera_crashes=$(grep -cE "camera.*received signal|destroyed mutex" $D/boot-$n.txt) bluetooth=$(settings get global bluetooth_on) sound=$(grep -c sndcard /proc/asound/cards) sim=$(getprop gsm.sim.state) battery=$c" >> $D/restart.txt
 [ $c -lt 25 ] && { rm -f $M; echo "stopped: low battery" >> $D/restart.txt; }; sync
 [ -f $M ] && /system/bin/svc power reboot || { sh $D/restore.sh; echo finished > $D/status; } ) &
