#!/system/bin/sh
# Suspend to RAM $1 times, woken by the RTC after 6 seconds.
# The cable must be unplugged: the USB controller refuses to suspend while connected.
D=/data/local/tmp/suspend; W=/sys/class/rtc/rtc0/wakealarm; S=/sys/kernel/debug/suspend_stats
s(){ awk "/^$1:/{print \$2}" $S; }
echo running > $D/status; input keyevent SLEEP; sleep 4; i=0
while [ $i -lt $1 ]; do a=$(s success); f=$(s fail); t=$(date +%s); echo 0 > $W; echo +6 > $W
 echo mem > /sys/power/state 2>/dev/null; e=$?; i=$((i+1))
 echo "$i exit=$e suspended=$(($(s success)-a)) failed=$(($(s fail)-f)) duration=$(($(date +%s)-t))s" >> $D/results.txt; sleep 2; done
echo 0 > $W; cat $S > $D/stats.txt; cat /sys/kernel/debug/wakeup_sources > $D/ws.txt; dmesg > $D/dmesg.txt; echo finished > $D/status
