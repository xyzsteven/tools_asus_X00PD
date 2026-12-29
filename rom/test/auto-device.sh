#!/system/bin/sh
# Runs on the phone (root), no screen lock set: apps, network, micro SD and storage. No camera, sound, calls or vibration.
D=/data/local/tmp/auto; S=/system/bin/settings
log(){ echo "$(date +%T) battery=$(cat /sys/class/power_supply/battery/capacity) battery_temp=$(($(cat /sys/class/power_supply/battery/temp)/10))C $*" >> $D/steps.txt; }
for k in screen_brightness_mode screen_brightness screen_off_timeout; do echo "$S put system $k $($S get system $k)"; done > $D/restore.sh
trap 'sh $D/restore.sh; input keyevent SLEEP; echo auto > /sys/power/wake_unlock; echo finished > $D/status' EXIT; trap 'exit 1' TERM INT HUP
echo auto > /sys/power/wake_lock; echo running > $D/status; logcat -b crash -c
$S put system screen_brightness_mode 0; $S put system screen_brightness 1; $S put system screen_off_timeout 600000
input keyevent WAKEUP; sleep 1; wm dismiss-keyguard; sleep 2; log "apps"
for i in 1 2 3; do for p in com.android.settings com.android.contacts com.android.deskclock com.android.dialer com.android.gallery3d com.android.messaging com.android.vending com.google.android.calculator com.google.android.calendar com.android.documentsui com.motorola.dolby.dolbyui org.omnirom.logcat code.name.monkey.retromusic com.rifsxd.ksunext; do
 pm path $p >/dev/null || { echo "$i $p not installed" >> $D/apps.txt; continue; }
 a=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER $p | tail -1); t=$(timeout 30 am start -W -n $a 2>&1 | sed -n 's/^TotalTime: //p'); sleep 2
 input swipe 360 1000 360 450 250; sleep 1; [ -n "$(pidof $p)" ] && h=alive || h=DEAD; echo "$i $p ${t:-FAILED}ms $h" >> $D/apps.txt; input keyevent HOME; sleep 1; done; done
log "network"; timeout 420 sh $D/network-device.sh > $D/network.txt 2>&1; log "network exit $?"
log "sd"; timeout 300 sh $D/sd-device.sh > $D/sd.txt 2>&1; log "sd exit $?"
log "storage"; F=$D/s.bin; dd if=/dev/urandom of=$D/p.bin bs=1048576 count=64 2>/dev/null; m=$(md5sum < $D/p.bin); b=0
for i in 1 2 3 4 5 6 7 8; do dd if=$D/p.bin of=$F bs=1048576 conv=fsync 2>/dev/null; echo 3 > /proc/sys/vm/drop_caches; [ "$(md5sum < $F)" = "$m" ] || b=$((b+1)); done; rm $F $D/p.bin; echo "storage rounds=8 errors=$b" > $D/storage.txt
logcat -b all -d -v threadtime > $D/logcat.txt; logcat -b crash -d > $D/crash.txt; dmesg > $D/dmesg.txt; log "done"
