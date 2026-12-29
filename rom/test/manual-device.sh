#!/system/bin/sh
# Runs on the phone (root) after a manual test: fingerprint, calls, camera, torch and crash state. Prints no numbers or names.
echo "selinux=$(getenforce) $(date) uptime=$(cut -d. -f1 /proc/uptime)s"
ls -la /data/tombstones /data/anr | grep -E 'tombstone_|anr_'; echo "crash:"; logcat -b crash -d -v time | tail -n 20
getprop | grep -E 'init.svc.*(camera|fps|audio|ril)' | grep -v boottime
dumpsys fingerprint | head -c 500; echo
dumpsys telecom | grep -aE 'SET_ACTIVE|SET_DISCONNECTED|SET_DIALING|SET_RINGING' | cut -c1-60
dumpsys media.camera | grep -aE ' : (CONNECT|DISCONNECT|ERROR|DIED)' | cut -c1-100
dumpsys media.camera | grep -c ' : Torch.*turned on'
ls -la /sdcard/DCIM/Camera | tail -n 40
