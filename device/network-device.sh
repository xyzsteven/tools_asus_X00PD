#!/system/bin/sh
# Cycle Wi-Fi, mobile data, airplane mode and Bluetooth. Never prints network names or addresses.
w0=$(settings get global wifi_on); b0=$(settings get global bluetooth_on)
trap '[ "$w0" = 0 ] && svc wifi disable || svc wifi enable; [ "$b0" = 0 ] && svc bluetooth disable || svc bluetooth enable; settings put global airplane_mode_on 0; am broadcast -a android.intent.action.AIRPLANE_MODE --ez state false >/dev/null' EXIT
wait_for(){ n=0; while [ $n -lt $1 ]; do eval "$2" && { echo "${n}s"; return; }; sleep 1; n=$((n+1)); done; echo FAILED; }
ping1(){ ping -c1 -W2 8.8.8.8 >/dev/null 2>&1; }
p(){ ping -c 15 -i 0.3 -W2 8.8.8.8 | tail -2 | tr '\n' ' '; echo; }
svc wifi disable; sleep 3; echo "mobile data: $(wait_for 20 ping1) $(getprop gsm.network.type)"; p
i=0; while [ $i -lt 5 ]; do svc wifi enable; echo "wifi on $i: $(wait_for 25 'ip addr show wlan0 2>/dev/null | grep -q "inet "')"; [ $i = 4 ] || { svc wifi disable; sleep 2; }; i=$((i+1)); done
sleep 2; echo "wifi ping:"; p
i=0; while [ $i -lt 5 ]; do svc bluetooth disable; m=$(wait_for 12 'dumpsys bluetooth_manager | grep -q "state: OFF"'); svc bluetooth enable; echo "bluetooth $i: off $m on $(wait_for 12 'dumpsys bluetooth_manager | grep -q "state: ON"')"; sleep 1; i=$((i+1)); done
svc wifi disable
i=0; while [ $i -lt 2 ]; do for s in 1 0; do settings put global airplane_mode_on $s; [ $s = 1 ] && b=true || b=false; am broadcast -a android.intent.action.AIRPLANE_MODE --ez state $b >/dev/null; [ $s = 1 ] && sleep 6; done
 echo "airplane mode $i: network back after $(wait_for 45 ping1)"; i=$((i+1)); done
