# Provoke eMMC hangs: read EXT_CSD repeatedly during reads and writes. 4.9 kernel only.
case $(uname -r) in 4.9.*) ;; *) echo "not a 4.9 kernel, aborting"; exit 1;; esac
F=/data/local/tmp/emmc-test.bin; E=/sys/kernel/debug/mmc0/mmc0:0001/ext_csd
[ -r $E ] || { echo "missing $E"; exit 1; }
t0=$(dmesg | grep -c "mmc0: Timeout"); n=0; failed=0; slow=0
trap 'kill $P 2>/dev/null; rm -f $F' EXIT
( while :; do dd if=/dev/zero of=$F bs=1048576 count=32 conv=fsync 2>/dev/null; echo 3 > /proc/sys/vm/drop_caches; dd if=$F of=/dev/null bs=1048576 2>/dev/null; sleep 1; done ) & P=$!
s=$(date +%s)
while [ $(( $(date +%s) - s )) -lt ${1:-50} ]; do
  a=$(date +%s); [ "$(cat $E 2>/dev/null | wc -c)" = 1025 ] || failed=$((failed+1))
  [ $(( $(date +%s) - a )) -ge 5 ] && slow=$((slow+1)); n=$((n+1))
done
echo "EXT_CSD reads=$n failed=$failed slow=$slow new timeouts=$(( $(dmesg | grep -c "mmc0: Timeout") - t0 ))"
