#!/bin/bash
R=/root/qianyu-build/rootfs
sed -n '175,237p' $R/usr/bin/qianyu
echo "=== waydroid-ui"
cat $R/usr/bin/qianyu-waydroid-ui
echo "=== 30-wine-exe.sh"
cat $R/etc/qianyu/modules/30-wine-exe.sh
echo "=== 40-waydroid-apk.sh"
cat $R/etc/qianyu/modules/40-waydroid-apk.sh
echo "=== waydroid app list help"
chroot $R /usr/bin/waydroid app --help 2>&1 | head -30