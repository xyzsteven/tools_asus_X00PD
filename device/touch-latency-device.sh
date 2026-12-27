#!/system/bin/sh
# Record only the timing of the power key and touches (no coordinates) for $1 seconds
D=/data/local/tmp/latency; rm -rf $D; mkdir -p $D
timeout $1 getevent -lt | grep --line-buffered -E "KEY_POWER|BTN_TOUCH|TRACKING_ID" > $D/ev.txt
dmesg | grep -E "Resume by fb|Suspend by fb|Esd started" > $D/dmesg.txt; echo finished > $D/status
