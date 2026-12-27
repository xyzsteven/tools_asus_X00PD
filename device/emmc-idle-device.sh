# Provoke eMMC hangs after idling: write briefly, stay idle, then read EXT_CSD. 4.9 kernel only.
case $(uname -r) in 4.9.*) ;; *) echo "not a 4.9 kernel, aborting"; exit 1;; esac
F=/data/local/tmp/emmc-test.bin; E=/sys/kernel/debug/mmc0/mmc0:0001/ext_csd
trap 'rm -f $F' EXIT
t0=$(dmesg | grep -c "mmc0: Timeout"); n=0; failed=0; slow=0; s=$(date +%s)
while [ $(( $(date +%s) - s )) -lt ${1:-150} ]; do
  for j in 0.02 0.1 0.3 0.6 1.1 2.1 3.1; do
    dd if=/dev/zero of=$F bs=1048576 count=4 conv=fsync 2>/dev/null; sleep $j
    a=$(date +%s); [ "$(cat $E 2>/dev/null | wc -c)" = 1025 ] || failed=$((failed+1))
    [ $(( $(date +%s) - a )) -ge 5 ] && slow=$((slow+1)); n=$((n+1))
  done
done
echo "after idle: EXT_CSD reads=$n failed=$failed slow=$slow new timeouts=$(( $(dmesg | grep -c "mmc0: Timeout") - t0 ))"
