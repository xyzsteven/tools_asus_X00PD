#!/usr/bin/env bash
# Build ROM targets: ./build.sh TARGET... (the whole ROM: ./build.sh nad)
set -eo pipefail
[ $# -gt 0 ] || { echo "Name at least one target; without one, m builds everything." >&2; exit 2; }
R=$(cd "$(dirname "$0")" && pwd)
"$R/link.sh"
export LC_ALL=C PATH="$R/../X00P-4.9/toolchain/host/bin:$PATH"   # bc, for the kernel
# The host /etc/mke2fs.conf has ext4 options the Android 10 mke2fs does not know.
export MKE2FS_CONFIG="$R/nusantara-10/system/extras/ext4_utils/mke2fs.conf"
cd "$R/nusantara-10"
set +e
source build/envsetup.sh >/dev/null 2>&1
lunch nad_X00P-userdebug >/dev/null 2>&1 || { echo "lunch failed" >&2; exit 1; }
m -k "$@"
