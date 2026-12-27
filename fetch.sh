#!/usr/bin/env bash
# Download the kernel source and toolchains in parallel
set -u; R="$(cd "$(dirname "$0")" && pwd)"; export GIT_TERMINAL_PROMPT=0
mkdir -p "$R/logs" "$R/downloads" "$R/toolchain"; CLANG=clang-r416183b
G=https://github.com/LineageOS/android_prebuilts_gcc_linux-x86
job(){ n=$1; shift; "$@" >"$R/logs/fetch-$n.log" 2>&1 && echo "OK $n" || echo "FAIL $n"; }
clang(){ [ -x "$R/toolchain/$CLANG/bin/clang" ] && return 0; mkdir -p "$R/toolchain/$CLANG" && curl -fL --retry 3 -sS "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/android12-release/$CLANG.tar.gz" -o "$R/downloads/$CLANG.tar.gz" && tar -xzf "$R/downloads/$CLANG.tar.gz" -C "$R/toolchain/$CLANG"; }
clone(){ [ -d "$3/.git" ] || git clone --depth 1 -b "$1" "$2" "$3"; }
job kernel clone x00pd-4.9 https://github.com/xyzsteven/kernel_asus_X00PD-4.9 "$R/kernel" &
job gcc64 clone lineage-19.1 ${G}_aarch64_aarch64-linux-android-4.9 "$R/toolchain/gcc64" &
job gcc32 clone lineage-19.1 ${G}_arm_arm-linux-androideabi-4.9 "$R/toolchain/gcc32" &
job clang clang &
wait
