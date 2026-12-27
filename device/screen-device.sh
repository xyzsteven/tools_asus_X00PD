#!/system/bin/sh
# Runs on the phone (root): cycle the screen for $1 seconds to provoke touch controller faults.
D=/data/local/tmp/screen; echo $$ > $D/pid; echo running > $D/status
old=$(settings get global stay_on_while_plugged_in)
trap 'settings put global stay_on_while_plugged_in $old' EXIT; trap 'echo stopped > $D/status; exit' TERM INT
last_error(){ dmesg | grep -E 'working abnormally|scanning stalled' | tail -1; }
screen_on(){ dumpsys power | grep -q mWakefulness=Awake; }
read u x < /proc/uptime; deadline=$((${u%.*} + $1)); n=0; g=0; prev=$(last_error)
while read u x < /proc/uptime; [ ${u%.*} -lt $deadline ]; do
  if screen_on; then sleep 5; continue; fi     # phone in use
  n=$((n+1)); input keyevent WAKEUP; sleep 3
  k=$(last_error)
  if [ -n "$k" ] && [ "$k" != "$prev" ]; then             # keep it on for 30 s: does the chip recover by itself?
    g=$((g+1)); settings put global stay_on_while_plugged_in 7
    sleep 30; /data/local/tmp/tpread 1 > $D/chip-$n.txt 2>&1; dmesg | tail -n 400 > $D/dmesg-$n.txt
    settings put global stay_on_while_plugged_in $old; prev=$(last_error)
  fi
  echo "$(date +%T) cycle=$n faults=$g" >> $D/results.txt
  input keyevent SLEEP; sleep $((n % 5 * 4 + 1))
done
dmesg > $D/dmesg-final.txt; echo finished > $D/status
