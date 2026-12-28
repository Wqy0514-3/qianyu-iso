#!/bin/bash
# 让安装后的系统首次启动 GRUB 菜单可见（避免 recordfail 时黑屏等待），并保留 3 秒自动启动
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
F=$R/etc/default/grub
sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' $F
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=3/' $F
grep -q '^GRUB_RECORDFAIL_TIMEOUT=' $F || echo 'GRUB_RECORDFAIL_TIMEOUT=5' >> $F
mkdir -p $OV/etc/default
cp -f $F $OV/etc/default/grub
grep -E '^GRUB_(TIMEOUT|DISTRIBUTOR|RECORDFAIL)' $F
# 重新生成 rootfs 的 grub.cfg（保持一致，供安装器参考）
mkdir -p $R/dev $R/proc $R/sys
mountpoint -q $R/dev || mount --bind /dev $R/dev
mountpoint -q $R/proc || mount --bind /proc $R/proc
mountpoint -q $R/sys || mount --bind /sys $R/sys
chroot $R update-grub >/dev/null 2>&1 || echo "update-grub warn (ignored)"
for d in sys proc dev; do umount $R/$d 2>/dev/null || true; done
grep -n 'timeout\|recordfail' $R/boot/grub/grub.cfg | head -8
echo GRUB_TIMEOUT_FIXED