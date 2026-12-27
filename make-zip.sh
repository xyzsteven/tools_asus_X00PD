#!/usr/bin/env bash
# Pack the built kernel as a zip for TWRP: make-zip.sh [output.zip]. The zip replaces the kernel in the boot partition.
set -euo pipefail
O=${1:+$(realpath -m "$1")}; cd "$(dirname "$0")"; R=$PWD; [ -d "$R/kernel" ] || R=$(dirname "$R")   # tools/ may sit next to or inside the work folder
AK=41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1; I=$R/out/arch/arm64/boot/Image.gz-dtb
K=; ! grep -q '^CONFIG_KSU=y' "$R/out/.config" || K=-KernelSU-Next
V=$(cat "$R/out/include/config/kernel.release"); O=${O:-$R/X00P-$V$K.zip}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git -C "$T" init -q; git -C "$T" fetch -q --depth 1 https://github.com/osm0sis/AnyKernel3 $AK; git -C "$T" checkout -q FETCH_HEAD
rm -rf "$T"/.git* "$T/modules" "$T/patch" "$T/ramdisk"
cp anykernel/anykernel.sh overlay/k49.rc "$I" "$T/"
[ -z "$K" ] || touch "$T/kernelsu"   # makes the zip refuse to install next to Magisk
cat - > "$T/banner" <<'A'

  __  __   ___     ___    ____
  \ \/ /  / _ \   / _ \  |  _ \
   \  /  | | | | | | | | | |_) |
   /  \  | |_| | | |_| | |  __/
  /_/\_\  \___/   \___/  |_|
          K  E  R  N  E  L
A
cat >> "$T/banner" <<B
 ------------------------------------
  Device  : ASUS ZenFone Max M1
  Linux   : ${V%%-*}
  Build   : ${V#*-}
  Root    : $([ -z "$K" ] && echo None || echo KernelSU-Next)
  Android : 10
 ------------------------------------
  By xyzsteven
  Thanks to danascape (StormBreaker)${K:+,
  KernelSU-Next}
 ------------------------------------
B
rm -f "$O"; (cd "$T"; zip -qr9 "$O" .); unzip -tq "$O"; sha256sum "$O"
