#!/bin/bash
# Build the whole ROM zip, check its content, then keep it in release/: [KERNEL=ksu|plain] debug/zip.sh LOGNAME
export KERNEL=${KERNEL:-ksu}; [ $KERNEL = plain ] && B=x00pd-4.9 V= || B=x00pd-4.9-ksu V=-KSU
R=$(cd "$(dirname "$0")/.." && pwd); P=$R/nusantara-10/out/target/product/X00P; L=$R/logs/${1:?log name}; K=$(git -C $R/../X00P-4.9/kernel rev-parse --short=12 $B)
date +%T; systemd-inhibit --what=sleep:idle --why="build ROM" $R/build.sh nad > $L 2>&1; rc=$?; date +%T; echo "rc $rc"; grep -aE '^FAILED|error:' $L | head; [ $rc = 0 ] || { tail -20 $L; exit $rc; }
cd $P || exit 1; Z=$(grep -aoE 'Nusantara-EOL-X00P-[0-9]+-UNOFFICIAL-[0-9]+\.zip' $L | tail -1); [ -f "$Z" ] || { echo "no zip found"; exit 1; }
echo "== $Z"; ok(){ [ "$1" = 0 ] && echo "ok    $2" || { echo "WRONG $2"; bad=1; }; }
unzip -tq "$Z" >/dev/null; ok $? "zip is intact"
T=$(mktemp -d); trap 'rm -rf $T' EXIT; unzip -p "$Z" boot.img > $T/boot.img
python3 -I - $T/boot.img "$K" <<'Y'; ok $? "kernel in the zip = commit $K, 5 device trees"
import sys,struct,zlib
b=open(sys.argv[1],'rb').read(); k=struct.unpack('<I',b[8:12])[0]; u=zlib.decompressobj(31); r=u.decompress(b[2048:2048+k])
sys.exit(not(('perf-g'+sys.argv[2]+' ').encode() in r and u.unused_data.count(b'\xd0\x0d\xfe\xed')==5))
Y
! head -c 2048 $T/boot.img | grep -aq 'androidboot.selinux='; ok $? "SELinux is enforcing"
n=$(python3 -I -c "import sys,zlib,struct;b=open(sys.argv[1],'rb').read();k=struct.unpack('<I',b[8:12])[0];print(zlib.decompressobj(31).decompress(b[2048:2048+k]).count(b'KernelSU'))" $T/boot.img); [ $KERNEL = ksu ] && [ $n -gt 0 ] || [ $KERNEL = plain -a $n = 0 ]; ok $? "variant $KERNEL ($n KernelSU strings in the kernel)"
unzip -p "$Z" META-INF/com/google/android/updater-script > $T/us; grep -oE 'by-name/[a-z]+' $T/us | sort -u | tr '\n' ' '; echo; [ "$(grep -oE 'by-name/[a-z]+' $T/us | sort -u | wc -l)" = 3 ]; ok $? "only writes system, vendor and boot"
F=$(ls -t obj/PACKAGING/target_files_intermediates/*.zip | head -1); [ "$(unzip -l $F | grep -cE 'bootlog.rc|bootsnap')" = 0 ]; ok $? "no boot logger"
unzip -p $F SYSTEM/etc/prop.default | grep -q 'ro.adb.secure=1'; ok $? "adb asks for authorization"
cmp -s <(unzip -p $F VENDOR/etc/media_profiles_V1_0.xml) $R/device_asus_X00PD/configs/media_profiles_V1_0.xml; ok $? "camera profiles"
for p in $R/device_asus_X00PD/patches/*/*.patch; do d=$R/nusantara-10/$(basename "$(dirname $p)" | tr _ /); git -C $d apply --reverse --check $p 2>/dev/null; ok $? "patch $(basename $p)"; done
for f in SYSTEM/product/priv-app/SystemUI/SystemUI.apk $(unzip -Z1 $F | grep -E '/(Gallery2|Launcher3QuickStep)\.apk$'); do a=$(echo $f | sed 's#^SYSTEM#system#'); cmp -s <(unzip -p $F $f) $a; ok $? "zip content = build output: $(basename $f) $(date -r $a +%F\ %T)"; done
$R/debug/check-keys.sh; ok $? "app signatures"
unzip -p "$Z" META-INF/com/android/otacert | cmp -s - $R/keys_asus_X00PD/releasekey.x509.pem; ok $? "zip signature"
ls -la --time-style=+%T "$Z"; [ -z "$bad" ] || exit 1
# Copied, because the next build overwrites the zip in out/
mkdir -p $R/release && cp --reflink=auto "$Z" "$R/release/${Z%.zip}$V.zip" && cd $R/release && sha256sum "${Z%.zip}$V.zip"
