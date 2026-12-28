#!/bin/bash
# In TWRP, read-only: compare system, vendor and boot on the phone with the build output, and list what GApps added.
P=$(cd "$(dirname "$0")/.." && pwd)/nusantara-10/out/target/product/X00P; W=$(mktemp -d); trap 'a shell "umount /tmp/s; umount /tmp/v" 2>/dev/null; rm -rf $W' EXIT
a() { adb "$@" </dev/null; }; [ "$(a get-state)" = recovery ] || { echo "phone is not in TWRP"; exit 1; }
a shell 'mkdir -p /tmp/s /tmp/v; mount -t ext4 -o ro,noload /dev/block/bootdevice/by-name/system /tmp/s; mount -t ext4 -o ro,noload /dev/block/bootdevice/by-name/vendor /tmp/v; df -h /tmp/s | tail -1'
h() { find . -type f -print0 | xargs -0 -P8 -n64 sha256sum | sort -k2; }
(cd $P/system && h > $W/s1) & (cd $P/vendor && h > $W/v1) &
a shell 'cd /tmp/s/system && find . -type f -print0 | xargs -0 sha256sum' | tr -d '\r' | sort -k2 > $W/s2 &
a shell 'cd /tmp/v && find . -type f -print0 | xargs -0 sha256sum' | tr -d '\r' | sort -k2 > $W/v2 &
n=$(stat -c %s $P/boot.img); a shell "head -c $n /dev/block/bootdevice/by-name/boot | sha256sum" | cut -c1-64 > $W/b & wait
[ "$(cat $W/b)" = "$(sha256sum < $P/boot.img | cut -c1-64)" ] && echo "boot matches" || echo "BOOT DIFFERS"
python3 -I - $W <<'Y'
import sys
r=lambda f:{l.split(None,1)[1].strip():l.split()[0] for l in open(sys.argv[1]+'/'+f)}
for n,a,b in(('system','s1','s2'),('vendor','v1','v2')):
    o,p=r(a),r(b); add=[k for k in p if k not in o]
    print(f"{n}: build {len(o)}, phone {len(p)}\n  changed {[k for k in o if k in p and o[k]!=p[k]]}\n  missing {[k for k in o if k not in p]}\n  added {len(add)}:",*[k for k in add if k.endswith('.apk') or 'google' not in k])
Y
a shell 'grep -aE "Installing zip|Installation complete|RC=|Aborted|insufficient" /tmp/recovery.log' | cut -c1-120
echo "encryption header (0 = data is empty): $(a exec-out 'dd if=/dev/block/bootdevice/by-name/userdata bs=4096 skip=6077305 count=1 2>/dev/null' | tr -d '\0' | wc -c)"
