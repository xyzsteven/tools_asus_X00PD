### AnyKernel3 setup for the ASUS ZenFone Max M1 (X00P / X00PD); AnyKernel3 by osm0sis @ xda-developers
properties() { '
kernel.string=Flashing X00P Kernel
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=1
device.name1=X00P
device.name2=X00PD
supported.versions=10
supported.patchlevels=
supported.vendorpatchlevels=
'; }

BLOCK=/dev/block/bootdevice/by-name/boot;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

. tools/ak3-core.sh;

# Replace only the kernel. The ROM's boot image may have no ramdisk at all.
ui_print " " "- Reading the boot image";
split_boot;

if [ -f $AKHOME/kernelsu ] && [ -f $SPLITIMG/ramdisk.cpio ]; then
  magiskboot cpio $SPLITIMG/ramdisk.cpio test;
  [ $? == 1 ] && abort "Magisk found. Uninstall it before using the KernelSU version. Aborting...";
fi;

# USB and the ADSP need this init file on 4.9; it does nothing useful or harmful on 3.18.
ui_print "- Installing the USB and audio init file";
RC=/vendor/etc/init/k49.rc;
mount /vendor 2>/dev/null;
mount -o rw,remount /vendor || abort "Could not make /vendor writable. Aborting...";
cp -f $AKHOME/k49.rc $RC && chmod 644 $RC && cmp $AKHOME/k49.rc $RC \
  || abort "Could not install $RC. Aborting...";
# Not checked: TWRP's chcon returns 1 when the label is already right.
chcon u:object_r:vendor_configs_file:s0 $RC;
mount -o ro,remount /vendor;

ui_print "- Writing the kernel";
flash_boot;
ui_print "- Kernel installed";
