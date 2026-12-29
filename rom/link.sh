#!/usr/bin/env bash
# Copy the work folders into the ROM source tree and link the kernel and its compiler. Run before every build.
# KERNEL=ksu (default) has KernelSU-Next, KERNEL=plain has no root.
set -euo pipefail
R=$(cd "$(dirname "$0")" && pwd); T=$R/nusantara-10; K=$R/../X00P-4.9
mkdir -p "$T"/{device,vendor,kernel}/asus
rsync -a --delete --exclude=.git "$R/device_asus_X00PD/" "$T/device/asus/X00P/"
rsync -a --delete --exclude=.git "$R/vendor_asus_X00PD/" "$T/vendor/asus/X00P/"
ln -sfn "$R/keys_asus_X00PD" "$T/vendor/asus/X00P-keys"
case ${KERNEL:=ksu} in ksu) B=x00pd-4.9-ksu;; plain) B=x00pd-4.9;; *) echo "KERNEL must be ksu or plain" >&2; exit 2;; esac
C=$(git -C "$K/kernel" rev-parse "$B")
[ -e "$T/kernel/asus/X00P" ] || git -C "$K/kernel" worktree add -q --detach "$T/kernel/asus/X00P" "$C"
git -C "$T/kernel/asus/X00P" checkout -q --detach "$C"
ln -sfn "$(realpath "$K/toolchain/clang-r416183b")" "$T/prebuilts/clang/host/linux-x86/clang-r416183b"
# Our changes to Nusantara repos: patches/<repo path with _>/*.patch, applied once.
for p in "$R"/device_asus_X00PD/patches/*/*.patch; do
  d=$T/$(basename "$(dirname "$p")" | tr _ /)
  git -C "$d" apply --reverse --check "$p" 2>/dev/null || git -C "$d" apply "$p"
done
