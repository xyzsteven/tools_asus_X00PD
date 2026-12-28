#!/bin/bash
# Copy the ROM zip to the X00P folder on the micro SD, compare, delete the old zip, reboot to TWRP, compare again: debug/push.sh ZIP [OLD_ZIP]
set -e; Z=$(readlink -f "$1"); N=$(basename "$Z"); a() { adb "$@" </dev/null; }
D=$(a shell 'ls -d /storage/*-*/X00P' | tr -d '\r' | head -1); case $D in /storage/*) ;; *) echo "micro SD not found, unlock the phone first"; exit 1;; esac
A=$(sha256sum "$Z" | cut -c1-64)
same() { B=$(a shell "sha256sum '$1/$N'" | cut -c1-64); [ ${#A} = 64 ] && [ "$A" = "$B" ]; }
same "$D" || a push "$Z" "$D/"; a shell sync; same "$D" || { echo "MISMATCH, not rebooting"; exit 1; }; echo "matches in Android"
[ -z "$2" ] || a shell "rm '$D/$2'; sync"
a reboot recovery; for i in $(seq 60); do [ "$(a get-state 2>/dev/null)" = recovery ] && a shell 'ls /external_sd/X00P' >/dev/null 2>&1 && break; sleep 1; done; sleep 5
for i in 1 2 3; do same /external_sd/X00P && { echo "matches in TWRP"; break; }; sleep 5; done
a shell 'ls /external_sd/X00P | grep -iE "nusantara|bitgapps"; mount | grep -cE " /data "'; date +%T
