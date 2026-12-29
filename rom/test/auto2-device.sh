#!/system/bin/sh
# Runs on the phone (root) after auto-device.sh: CPU, RAM, sensors, rotation, LED, scrolling, video, silent audio, app compiler. No camera or vibration.
D=/data/local/tmp/auto2; S=/system/bin/settings; V=/sdcard/Movies/auto-test.mp4; O=$D/media.txt
log(){ echo "$(date +%T) battery=$(cat /sys/class/power_supply/battery/capacity) battery_temp=$(($(cat /sys/class/power_supply/battery/temp)/10))C $*" >> $D/steps.txt; }
echo waiting > $D/status; i=0; while [ "$(cat /data/local/tmp/auto/status 2>/dev/null)" = running ] && [ $i -lt 1500 ]; do sleep 2; i=$((i+2)); done
for k in screen_brightness_mode screen_brightness screen_off_timeout accelerometer_rotation user_rotation; do v=$($S get system $k); [ "$v" = null ] || echo "$S put system $k $v"; done > $D/restore.sh
vol=$(media volume --stream 3 --get 2>/dev/null | sed -n 's/.*volume is \([0-9]*\) in.*/\1/p')
trap 'sh $D/restore.sh; [ -z "$vol" ] || media volume --stream 3 --set $vol >/dev/null 2>&1; rm -f $V; input keyevent HOME; input keyevent SLEEP; echo auto2 > /sys/power/wake_unlock; echo finished > $D/status' EXIT; trap 'exit 1' TERM INT HUP
echo auto2 > /sys/power/wake_lock; echo running > $D/status; logcat -b crash -c
$S put system screen_brightness_mode 0; $S put system screen_brightness 1; $S put system screen_off_timeout 600000; $S put system accelerometer_rotation 0
input keyevent WAKEUP; sleep 1; wm dismiss-keyguard; sleep 2; log media; mkdir -p /sdcard/Movies
{ echo "== rotation"; am start -W -a android.settings.SETTINGS >/dev/null; for x in 1 0; do $S put system user_rotation $x; sleep 2; dumpsys window displays | grep -oE 'cur=[0-9x]*' | head -1; done
echo "== sensors"; dumpsys sensorservice | grep -E '^0x|^ *[0-9a-fx]+\).*\|' | cut -c1-100 | head -20; $S put system accelerometer_rotation 1; sleep 3; dumpsys sensorservice | sed -n '/Recent Sensor events/,/Active sensors/p' | cut -c1-110 | head -30; $S put system accelerometer_rotation 0
echo "== LED"; for l in red green; do a=$(cat /sys/class/leds/$l/brightness); echo 255 > /sys/class/leds/$l/brightness; sleep 1; echo "$l=$(cat /sys/class/leds/$l/brightness)"; echo $a > /sys/class/leds/$l/brightness; done
echo "== scroll and record"; am start -a android.settings.SETTINGS >/dev/null; sleep 2; dumpsys gfxinfo com.android.settings reset >/dev/null
screenrecord --bit-rate 8000000 --time-limit 15 $V & i=0; while [ $i -lt 12 ]; do input swipe 360 1100 360 350 250; input swipe 360 350 360 1100 250; i=$((i+1)); done
dumpsys gfxinfo com.android.settings | grep -E 'Total frames|Janky|percentile'; wait $!; ls -l $V | awk '{print "recording",$5,"bytes"}'
echo "== play video"; am start -W -a android.intent.action.VIEW -t video/mp4 -d file://$V com.android.gallery3d 2>&1 | grep -E 'Status|Activity|rror'; sleep 6; dumpsys media.metrics | grep codec | grep -oE 'mediaCodecName=[^,]*|android.media.mediacodec.(codec|mode|width|height)=[^,]*' | tail -8 | tr '\n' ' '; echo; input keyevent HOME
echo "== audio, volume 0"; media volume --stream 3 --set 0 >/dev/null 2>&1
W=$(ls /sdcard/DCIM/Camera/VID_*.mp4 2>/dev/null | head -1); if [ -z "$W" ]; then echo "no video with sound on the phone, skipped"; elif media volume --stream 3 --get 2>/dev/null | grep -q "volume is 0 in"; then am start -W -a android.intent.action.VIEW -t video/mp4 -d "file://$W" com.android.gallery3d 2>&1 | grep -E 'Status|rror'; sleep 3
for n in 1 2 3; do for f in /proc/asound/card0/pcm*p/sub0/status; do grep -q RUNNING $f && echo "$n: ${f#/proc/asound/card0/} $(grep hw_ptr $f)"; done; sleep 1; done; am force-stop com.android.gallery3d; else echo "volume is not 0, skipped"; fi; } > $O 2>&1
log compiler; for p in code.name.monkey.retromusic com.android.dialer com.android.gallery3d org.lineageos.snap com.asus.camera app.grapheneos.camera com.rifsxd.ksunext; do pm path $p >/dev/null || continue; echo "$p $(timeout 280 cmd package compile -m speed -f $p 2>&1 | tail -1)" >> $D/compile.txt; done
input keyevent SLEEP; log cpu; timeout 500 sh $D/cpu-device.sh > $D/cpu.txt 2>&1; log "cpu exit $?"; echo "online=$(cat /sys/devices/system/cpu/online)" >> $D/cpu.txt
logcat -b all -d -v threadtime > $D/logcat.txt; logcat -b crash -d > $D/crash.txt; dmesg > $D/dmesg.txt; ls -la /data/tombstones /data/anr > $D/traces.txt; log done
