# Kernel tools for the ASUS ZenFone Max M1 (X00P / X00PD)

Build, boot and test scripts for
[kernel_asus_X00PD-4.9](https://github.com/xyzsteven/kernel_asus_X00PD-4.9).

> [!WARNING]
> These scripts need a rooted phone and were written for one test device. They only
> boot the kernel from RAM with `fastboot boot`. The zip from `make-zip.sh` does write to the phone.

## Requirements

- Linux with `bash`, `git`, `curl`, `make`, `bc`, `python3`, `adb` and `fastboot`
- A phone with an unlocked bootloader and Magisk root
- The boot image of the installed ROM, patched by Magisk

## Build and boot

```sh
./fetch.sh                      # kernel source and toolchains
./build.sh Image.gz-dtb
./mkbootimg.py backup/boot.img out/arch/arm64/boot/Image.gz-dtb overlay/k49.rc test.img
./boot-ram.sh SERIAL test.img results/boot
```

A normal reboot returns to the installed kernel.

`mkbootimg.py` expects boot image header v0 with an uncompressed ramdisk.

## Make a zip for TWRP

```sh
./make-zip.sh [output.zip]
```

This packs the last build with [AnyKernel3](https://github.com/osm0sis/AnyKernel3) by osm0sis. The zip replaces
the kernel in the boot partition and installs `overlay/k49.rc` to `/vendor/etc/init/`. A KernelSU-Next
build is detected on its own, and its zip refuses to install next to Magisk.

## Tests

Run these on the computer. They copy their counterpart from `device/` to the phone.

| Script | What it checks |
|---|---|
| `boot-check.sh IMAGE LOGDIR` | Boots an image, then checks touch, LED, micro SD and kernel warnings |
| `soak-test.sh start [minutes]` | Long run: eMMC and micro SD data, screen on time, touch controller errors |
| `screen-test.sh start [minutes]` | Cycles the screen to provoke touch controller faults |
| `sd-test.sh LOGDIR` | micro SD write, read back and sleep/wake |
| `emmc-test.sh LOGDIR [seconds]` | eMMC hangs under load |
| `idle-test.sh start` | Battery drain and suspend with the cable unplugged |
| `touch-latency.sh start [seconds]` | Delay from the power key to the first touch |

`soak-test.sh`, `screen-test.sh`, `idle-test.sh` and `touch-latency.sh` run in the background on
the phone. Fetch their results with `results LOGDIR`.

These have no wrapper. Push them to `/data/local/tmp` and run them as root with `sh`:

| Script | What it checks |
|---|---|
| `device/cpu-device.sh` | Checksums on every core and frequency, CPU hotplug, 288 MB of RAM |
| `device/network-device.sh` | Repeated Wi-Fi, mobile data, Bluetooth and airplane mode cycles |
| `device/media-device.sh` | Brightness, rotation, sensors, vibrator, LED, video and audio |
| `device/suspend-device.sh COUNT` | Suspend to RAM with RTC wake-up; create `/data/local/tmp/suspend` first and unplug the cable |
| `device/emmc-idle-device.sh [seconds]` | eMMC hangs after idling |

`boot-check.sh` and `screen-test.sh` also need `tpread`, a read-only GT917D register reader:

```sh
toolchain/clang-r416183b/bin/clang --target=aarch64-linux-android -nostdlib -static -O2 \
  -fno-builtin -fuse-ld=lld -o tpread tpread.c
adb push tpread /data/local/tmp/ && adb shell chmod 755 /data/local/tmp/tpread
```

## ROM

`rom/` holds the scripts for the Nusantara 10 build. They expect this layout:

```
X00P-4.9/                 this repository, with kernel/ and toolchain/
X00P-ROM/                 a copy of the content of rom/
  device_asus_X00PD/      https://github.com/xyzsteven/device_asus_X00PD
  vendor_asus_X00PD/      https://github.com/xyzsteven/vendor_asus_X00PD
  keys_asus_X00PD/        your own signing keys, never public
  nusantara-10/           the ROM source, see https://github.com/xyzsteven/manifest_asus_X00PD
  logs/
```

The kernel repository needs the branches `x00pd-4.9` and `x00pd-4.9-ksu`. `toolchain/host/bin` must contain `bc` if the system has none.

With this layout, do not add `x00pd.xml` to the ROM source. `link.sh` copies the device and vendor folders into it.

| Script | What it does |
|---|---|
| `link.sh` | Copies the folders into the ROM source, links the kernel and compiler, applies the patches |
| `build.sh TARGET...` | Runs `link.sh`, then builds targets |
| `debug/zip.sh LOGNAME` | Builds the whole ROM zip, checks its content and copies it to `release/` |
| `debug/check-keys.sh` | Checks that no app is signed with the public test keys; `zip.sh` runs it too |
| `debug/push.sh ZIP [OLD_ZIP]` | Copies the zip to the micro SD, compares it and reboots to TWRP |
| `debug/check-install.sh` | In TWRP: compares the installed ROM with the build |
| `debug/check-boot.sh NAME` | After a boot: saves the logs and lists crashes |
| `test/restart.sh start [times]` | Reboots the phone several times and records every boot |
| `test/full.sh start [rounds] [gap]` | Runs every automatic test on the phone, about 25 minutes a round |
| `test/full.sh results LOGDIR` | Fetches the logs and prints one line per check |
| `test/manual-device.sh` | After testing by hand: camera, torch, fingerprint and call events, crashes |

`test/full.sh` covers apps, Wi-Fi, Bluetooth, micro SD, storage, screen, video, app compiler, CPU, RAM, sensors, speaker,
microphone, GPS signal, crashes and SELinux denials. It runs without the computer once started. It needs a saved Wi-Fi network, root for the
shell, no screen lock, and `test/hw/HwTest.jar`, which `test/hw/build.sh` compiles once from the ROM source. Camera, torch,
fingerprint and calls need a person; afterwards run `adb shell "su -c sh" < test/manual-device.sh`.

Set `KERNEL=plain` to build without root. The default, `KERNEL=ksu`, includes KernelSU-Next and adds `-KSU` to the zip name.

`debug/push.sh` reboots the phone and deletes `OLD_ZIP` from the micro SD. `test/restart.sh` needs KernelSU-Next.

## Privacy

Kernel logs and partition backups can contain serial numbers, Wi-Fi names or the IMEI. Keep them
in `results/` and `backup/`, which git ignores, and never publish them.

## License

[GPL-2.0](LICENSE), like the kernel. AnyKernel3, which `make-zip.sh` downloads, has its own license.

## Credits

- [danascape](https://github.com/danascape) for the X00P 4.9 kernel tree
- Claude (Anthropic) for writing and testing these scripts
