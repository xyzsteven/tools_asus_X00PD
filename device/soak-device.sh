#!/system/bin/sh
# Runs on the phone (root): repeat the scenario for $1 seconds. No camera, personal data or reboot.
D=/data/local/tmp/soak; F=/data/local/tmp/soak.bin; SDC=$(ls -d /mnt/media_rw/*-* 2>/dev/null | head -1); G=$SDC/soak.bin
echo $$ > $D/pid; echo -1000 > /proc/$$/oom_score_adj; echo running > $D/status
trap 'rm -f $F; [ -n "$SDC" ] && rm -f $G' EXIT; trap 'echo stopped > $D/status; exit' TERM INT
cs(){ read u x < /proc/uptime; echo ${u%.*}${u#*.}; }          # time in 1/100 s
timed(){ a=$(cs); "$@" >/dev/null 2>&1 || bad=$((bad+1)); m=$(( $(cs) - a )); [ $m -gt $max ] && max=$m; }
write_file(){ dd if=$D/pattern of=$1 bs=1048576 count=$2 conv=fsync; }
verify(){ echo 3 > /proc/sys/vm/drop_caches; [ "$(dd if=$1 bs=1048576 2>/dev/null | md5sum)" = "$md" ]; }
problems(){ dmesg | grep -E 'mmc[01]: (Timeout|Failed)|data txfr|EXT4-fs error|I/O error|WARNING:|BUG:|scanning stalled|working abnormally|blocked for more'; }
screen_on(){ dumpsys power | grep -q mWakefulness=Awake; }
dd if=/dev/urandom of=$D/pattern bs=1048576 count=16 2>/dev/null; md=$(md5sum < $D/pattern)
before=$(cs); n=0; prev=$(problems | wc -l)
while [ $(( ($(cs) - before) / 100 )) -lt $1 ]; do
  n=$((n+1)); bad=0; max=0; wake=-
  read t < /sys/class/power_supply/battery/temp; read c < /sys/class/power_supply/battery/capacity
  if [ $t -gt 450 ] || [ $c -lt 20 ]; then echo "$(date +%T) $n paused temp=$t battery=$c" >> $D/results.txt; sleep 120; continue; fi
  # 1. Like recording video: write 2 MB/s for 15 s, then stay idle for 15 s
  i=0; while [ $i -lt 15 ]; do timed dd if=$D/pattern of=$F bs=1048576 count=2 seek=$((i*2)) conv=notrunc,fsync; sleep 1; i=$((i+1)); done
  sleep 15; timed write_file $F 16; timed verify $F
  # 2. Many small synced writes, like apps do
  i=0; while [ $i -lt 30 ]; do timed dd if=$D/pattern of=$F bs=4096 count=1 seek=$((i*7)) conv=notrunc,fsync; i=$((i+1)); done
  # 3. Micro SD
  [ -n "$SDC" ] && { timed write_file $G 16; timed verify $G; }
  # 4. Screen on and off, unless the phone is in use
  if ! screen_on; then
    input keyevent WAKEUP; sleep 6
    wake=$(logcat -d -b system -s PowerManagerService | sed -n 's/.*Screen on took \([0-9]*\).*/\1/p' | tail -1)
    input keyevent SLEEP
  fi
  # 5. Idle for varying times, then touch the storage again
  sleep $(( (n % 4) * 15 + 5 )); timed write_file $F 4
  k=$(problems | wc -l); [ $k -gt $prev ] && { problems | tail -n $((k-prev)) >> $D/problems.txt; dmesg > $D/dmesg-$n.txt; }
  echo "$(date +%T) round=$n bad=$bad io_max=${max} wake=${wake:-?} new_problems=$((k>prev?k-prev:0)) temp=$t battery=$c" >> $D/results.txt; prev=$k
done
dmesg > $D/dmesg-final.txt; echo finished > $D/status
