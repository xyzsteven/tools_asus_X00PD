#!/usr/bin/env bash
# Build the X00P 4.9 kernel. Usage: ./build.sh [make targets...]; output goes to out/
set -eu
R="$(cd "$(dirname "$0")" && pwd)"
export PATH="$R/toolchain/clang-r416183b/bin:$R/toolchain/gcc64/bin:$R/toolchain/gcc32/bin:$R/toolchain/host/bin:$PATH"
export KBUILD_BUILD_USER=x00p KBUILD_BUILD_HOST=local
M=(make -C "$R/kernel" O="$R/out" ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu-
   CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- -j"${JOBS:-$(nproc)}")
[ -f "$R/out/.config" ] || "${M[@]}" X00P_defconfig
"${M[@]}" "$@"
