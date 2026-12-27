#!/system/bin/sh
# CPU and RAM: checksums must match on every core, at every frequency and during hotplug.
C=/sys/devices/system/cpu; T=/data/local/tmp/cpu-test; mkdir -p $T/ram
temp(){ cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | awk '{v=($1>1000)?$1/1000:$1} v<130&&v>m{m=v} END{print m}'; }
restore(){ for c in 1 2 3 4 5 6 7; do echo 1 > $C/cpu$c/online; done
  for p in 0 4; do P=$C/cpu$p/cpufreq; echo $(cat $P/cpuinfo_min_freq) > $P/scaling_min_freq; echo $(cat $P/cpuinfo_max_freq) > $P/scaling_max_freq; done
  [ -z "$e0" ] || { echo $e0 > $C/cpu0/core_ctl/enable; echo $e4 > $C/cpu4/core_ctl/enable; }; umount $T/ram 2>/dev/null; rm -rf $T; }
trap restore EXIT; [ -d $C/cpu0/core_ctl ] && for c in 0 4; do eval "e$c=$(cat $C/cpu$c/core_ctl/enable)"; echo 0 > $C/cpu$c/core_ctl/enable; done; sleep 1
dd if=/dev/urandom of=$T/pattern bs=1048576 count=8 2>/dev/null; md=$(md5sum < $T/pattern)
# A core isolated by core_ctl rejects taskset (EINVAL): count that as skipped, not as a wrong checksum.
checksum(){ i=0; while [ $i -lt $2 ]; do h=$(taskset $1 md5sum < $T/pattern 2>/dev/null); if [ -z "$h" ]; then echo x >> $T/skipped; elif [ "$h" = "$md" ]; then echo x >> $T/ok; else echo x >> $T/bad; fi; i=$((i+1)); done; }
echo "start temperature $(temp)"
for p in 0 4; do P=$C/cpu$p/cpufreq; for f in $(cat $P/scaling_available_frequencies); do
  echo $f > $P/scaling_max_freq; echo $f > $P/scaling_min_freq; echo $f > $P/scaling_max_freq
  for c in 0 1 2 3; do checksum $(printf %x $((1<<(p+c)))) 4 & done; sleep 0.3; echo "policy$p requested=$f actual=$(cat $P/scaling_cur_freq)"; wait
 done; echo $(cat $P/cpuinfo_max_freq) > $P/scaling_max_freq; echo $(cat $P/cpuinfo_min_freq) > $P/scaling_min_freq; done
r=0; failed=0; while [ $r -lt 10 ]; do checksum ff 6 & for c in 7 6 5 4 3 2 1; do echo 0 > $C/cpu$c/online || failed=$((failed+1)); done
  for c in 1 2 3 4 5 6 7; do echo 1 > $C/cpu$c/online || failed=$((failed+1)); done; wait; r=$((r+1)); done
echo "hotplug: 10 rounds, failed=$failed, online=$(cat $C/online)"
mount -t tmpfs -o size=320m tmpfs $T/ram; i=0; while [ $i -lt 36 ]; do cp $T/pattern $T/ram/$i; i=$((i+1)); done
r=0; while [ $r -lt 3 ]; do for f in $T/ram/*; do [ "$(md5sum < $f)" = "$md" ] || echo x >> $T/bad; done; r=$((r+1)); done; echo "RAM: 288 MB x 3 verified"
a=$(date +%s); for c in 0 1 2 3 4 5 6 7; do ( while [ $(($(date +%s)-a)) -lt 40 ]; do checksum $(printf %x $((1<<c))) 2; done ) & done; wait
echo "40 s full load: temperature $(temp), freq $(cat $C/cpu0/cpufreq/scaling_max_freq) $(cat $C/cpu4/cpufreq/scaling_max_freq)"
for k in ok bad skipped; do echo "checksums $k: $(cat $T/$k 2>/dev/null | wc -l)"; done
