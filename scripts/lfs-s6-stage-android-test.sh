#!/bin/bash
# 仅用于虚拟机联调：把安卓测试脚本、标记文件和测试 APK 放入 LFS（最终镜像前需删除）
set -eu
L=/root/qianyu-lfs/lfs
SCRIPTS=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts
rm -f /root/android-test.sh /root/wd-test-qr.apk /root/wd-test-calc.apk
mkdir -p "$L/etc/qianyu" "$L/root"
cp -f "$SCRIPTS/lfs-s6-android-vm-test.sh" "$L/root/android-test.sh"
chmod 755 "$L/root/android-test.sh"
printf '/root/android-test.sh\n' > "$L/etc/qianyu/demo-android"
cp -f /root/qianyu-lfs/sources/s6/waydroid/apk/org.jpi59.ethicqrscanner_4.apk "$L/root/wd-test-qr.apk"
cp -f /root/qianyu-lfs/sources/s6/waydroid/apk/com.darkempire78.opencalculator_53.apk "$L/root/wd-test-calc.apk"
ls -l "$L/root/android-test.sh" "$L/etc/qianyu/demo-android" "$L/root/wd-test-qr.apk" "$L/root/wd-test-calc.apk"