#!/system/bin/sh
# Display, sensors, video and audio. Unlock the screen first. Settings are restored on exit.
# Needs Gallery Go and Retro Music with at least one song in its library.
T=/sdcard/Movies/kernel-test.mp4; S="settings"; g="system"
for k in screen_off_timeout screen_brightness screen_brightness_mode accelerometer_rotation user_rotation; do eval "v_$k=$($S get $g $k)"; done
trap 'for k in screen_off_timeout screen_brightness screen_brightness_mode accelerometer_rotation user_rotation; do eval "$S put $g $k \$v_$k"; done; am force-stop com.google.android.apps.photosgo; am force-stop code.name.monkey.retromusic; rm -f $T; input keyevent HOME' EXIT
$S put $g screen_off_timeout 600000; $S put $g accelerometer_rotation 0; $S put $g screen_brightness_mode 0
echo "MEDIA-TEST-START" > /dev/kmsg
echo "== brightness"; for b in 10 128 255; do $S put $g screen_brightness $b; sleep 1; echo "requested $b -> panel $(cat /sys/class/leds/lcd-backlight/brightness) wled $(cat /sys/class/leds/wled/brightness)"; done; $S put $g screen_brightness 60
echo "== rotation"; for x in 1 0; do $S put $g user_rotation $x; sleep 2; dumpsys window displays | grep -oE 'cur=[0-9x]*' | head -1; done
echo "== sensor"; $S put $g accelerometer_rotation 1; $S put $g screen_brightness_mode 1; sleep 3
dumpsys sensorservice | sed -n '/Recent Sensor events/,/Active sensors/p' | grep -A1 -E 'events' | cut -c1-120 | head -40; $S put $g accelerometer_rotation 0; $S put $g screen_brightness_mode 0
echo "== vibrator and LED"; cmd vibrator vibrate 300 test; echo "vibrator exit=$?"; for l in red green; do a=$(cat /sys/class/leds/$l/brightness); echo 255 > /sys/class/leds/$l/brightness; sleep 1; echo "$l=$(cat /sys/class/leds/$l/brightness)"; echo $a > /sys/class/leds/$l/brightness; done
echo "== scroll + record (hardware encoder)"; am start -a android.settings.SETTINGS >/dev/null; sleep 2; dumpsys gfxinfo com.android.settings reset >/dev/null
screenrecord --bit-rate 8000000 --time-limit 15 $T & i=0; while [ $i -lt 12 ]; do input swipe 360 1100 360 350 250; input swipe 360 350 360 1100 250; i=$((i+1)); done
dumpsys gfxinfo com.android.settings | grep -E 'Total frames|Janky|percentile'; wait; ls -l $T | awk '{print "recording",$5,"bytes"}'
echo "== play video"; logcat -c; am start -a android.intent.action.VIEW -t video/mp4 -d file://$T -n com.google.android.apps.photosgo/.oneup.ExternalOneUpActivity 2>&1 | grep -iE 'error|exception'; sleep 6
dumpsys media.metrics | grep -E 'codec' | tail -4 | cut -c1-330; logcat -d | grep -E 'OMX.qcom|Dropped|OMX.*[Ee]rror' | tail -6 | cut -c1-160; dumpsys window | grep mCurrentFocus | cut -c1-120
echo "== audio"; am start -n code.name.monkey.retromusic/.activities.MainActivity >/dev/null 2>&1; sleep 4; input keyevent 126
for n in 1 2 3 4 5; do sleep 2; for f in /proc/asound/card0/pcm*p/sub0/status; do grep -q RUNNING $f && echo "$n: ${f#/proc/asound/card0/} $(grep hw_ptr $f)"; done; done
dumpsys media.audio_flinger | grep -i underrun | head -3 | cut -c1-120; input keyevent 127
