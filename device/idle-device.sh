#!/system/bin/sh
# Runs on the phone (root). Records from cable unplugged to plugged back in.
# No wakelock: "sleep" stops while the phone is suspended, so it never wakes the phone.
# Usage: idle-device.sh [seconds]   -> with a number: trial run, does not wait for the cable
D=/data/local/tmp/idle; P=/sys/class/power_supply
echo $$ > $D/pid; echo -1000 > /proc/$$/oom_score_adj
usb(){ read u < $P/usb/present; [ "$u" = 1 ]; }
mono(){ while read a b c d; do [ "$a $b" = "now at" ] && { echo $c; return; }; done < /proc/timer_list; }
sample(){
  read up x < /proc/uptime; read q < $P/battery/charge_counter; read cap < $P/battery/capacity
  read v < $P/battery/voltage_now; read t < $P/battery/temp; read l < /sys/class/leds/lcd-backlight/brightness
  echo "$(date +%s) $up $(mono) $q $cap $v $t $l" >> $D/samples.txt
}
snapshot(){
  sample
  cat /sys/kernel/debug/wakeup_sources > $D/$1.ws
  cat /sys/kernel/debug/suspend_stats > $D/$1.sus
  cat /sys/kernel/debug/rpm_master_stats > $D/$1.rpm
  cat /proc/interrupts > $D/$1.irq
}
if [ -n "$1" ]; then
  echo try > $D/status; snapshot before; sleep $1; snapshot after
else
  echo waiting > $D/status
  while usb; do sleep 2; done
  snapshot before; echo running > $D/status; n=0
  while sleep 10; do
    usb && break
    n=$((n+1)); [ $((n%30)) = 0 ] && sample
  done
  snapshot after
fi
dmesg > $D/dmesg.txt
echo finished > $D/status
