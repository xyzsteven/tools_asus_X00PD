#!/system/bin/sh
# micro SD test on the phone (root): write, read back, sleep/wake. Deletes only its own files.
MB=128; FILES="1 2 3 4"; T=/data/local/tmp/sd-test; M=/sys/kernel/debug/mmc1
K=$(grep -m1 " /mnt/media_rw/.* rw," /proc/mounts); K=${K#* }; K=${K%% *}
[ -d "$K" ] || { echo "FAILED: micro SD is not mounted"; exit 1; }
S=$K/.sd-test-49
[ -e "$S" ] && { echo "FAILED: folder .sd-test-49 already exists on the card, leaving it alone"; exit 1; }
[ $(df -k "$K" | tail -1 | awk '{print $4}') -gt 2097152 ] || { echo "FAILED: less than 2 GB free"; exit 1; }
cleanup(){ for i in $FILES; do rm -f "$S/$i.bin" $T/$i.bin; done; rmdir "$S" $T 2>/dev/null; sync; }
trap cleanup EXIT; trap 'exit 1' HUP INT TERM PIPE
mkdir -p $T && mkdir "$S" || exit 1
bad=0; cs(){ read u x < /proc/uptime; echo ${u%.*}${u#*.}; }   # 1/100 s; the phone shell is 32-bit only
drop_cache(){ echo 1 > /proc/sys/vm/drop_caches; }   # read from the card, not from RAM
crc(){ grep "Data CRC" $M/err_stats | tr -dc 0-9; }
rate(){ echo "$1: $((MB*4*100/($3-$2))) MB/s (total CRC $(crc))"; }
cat $M/err_stats | sed 's/^/BEFORE /'
for i in $FILES; do dd if=/dev/urandom of=$T/$i.bin bs=1048576 count=$MB 2>/dev/null; eval h$i=$(sha256sum < $T/$i.bin | cut -c1-64); done
a=$(cs); for i in $FILES; do dd if=$T/$i.bin of="$S/$i.bin" bs=1048576 conv=fsync 2>/dev/null || { echo "WRITE ERROR $i"; bad=$((bad+1)); }; done; rate write $a $(cs)
for r in 1 2 3; do
  drop_cache; a=$(cs)
  for i in $FILES; do eval h=\$h$i; [ "$(sha256sum < "$S/$i.bin" | cut -c1-64)" = "$h" ] || { echo "BAD data in file $i round $r"; bad=$((bad+1)); }; done
  rate "read+verify round $r" $a $(cs)
  [ $r = 1 ] && grep -E "^clock|timing|bus width|signal" $M/ios | sed 's/^/IOS /'
done
slept=0
for n in $(seq 1 20); do
  for d in 1 2 3 4 5 6 7 8; do sleep 1; grep -q "^clock:.*[^0-9]0 Hz" $M/ios && { slept=$((slept+1)); break; }; done
  i=$((n%4+1)); drop_cache
  x=$(dd if="$S/$i.bin" bs=1048576 skip=$((n*5)) count=4 2>/dev/null | sha256sum); y=$(dd if=$T/$i.bin bs=1048576 skip=$((n*5)) count=4 2>/dev/null | sha256sum)
  [ "$x" = "$y" ] || { echo "BAD data after wake $n"; bad=$((bad+1)); }
done
echo "sleep/wake: 20 reads, the card was really off before $slept of them (total CRC $(crc))"
cat $M/err_stats | sed 's/^/AFTER /'
echo "ERRORS: $bad"
