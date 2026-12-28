#!/bin/bash
# 1) 桌面新增「终端」快捷方式（rootfs skel）
# 2) 卸载自带 KDE 游戏（kmahjongg/kmines/kpat/ksudoku 及 kdegames 数据/库）
R=/root/qianyu-build/rootfs
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null || true; done

echo "--- packages in games section:"
dpkg-query --root=$R -W -f='${Section}\t${Package}\n' 2>/dev/null | awk -F'\t' '$1 ~ /^games/ {print $2}' | tr '\n' ' '; echo
echo "--- rdeps of libkf5kdegames7:"
apt-cache rdepends --installed --no-recommends --no-suggests --no-enhances libkf5kdegames7 2>/dev/null | head -12

chroot $R apt-get purge -y kmahjongg kmines kpat ksudoku kdegames-card-data-kf5 kdegames-mahjongg-data-kf5 libkf5kdegames7 libkf5kdegames-data 2>&1 | tail -6

cp -f /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay/etc/skel/Desktop/terminal.desktop $R/etc/skel/Desktop/terminal.desktop
chmod 755 $R/etc/skel/Desktop/*.desktop
echo "--- skel Desktop now:"
ls -l $R/etc/skel/Desktop/
echo "--- apps left matching games:"
ls $R/usr/share/applications/ 2>/dev/null | grep -Ei 'kmahjongg|kmines|kpat|ksudoku' || echo NONE