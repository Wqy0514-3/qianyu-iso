#!/bin/bash
# 停掉在跑的 qianyu 构建并列出 rootfs 中的 KDE 游戏包
for p in $(pgrep -f 'mksquashfs /root/qianyu-build'); do kill -9 $p 2>/dev/null; done
for p in $(pgrep -f 'build-in-wsl.sh repack'); do kill -9 $p 2>/dev/null; done
sleep 1
rm -f /root/qianyu-build/iso_tree/casper/filesystem.squashfs.new
echo "--- remaining builders:"
pgrep -af 'mksquashfs /root/qianyu-build|build-in-wsl.sh' || echo KILLED
echo "--- installed games:"
chroot /root/qianyu-build/rootfs dpkg-query -W -f='${Status} ${Package}\n' 2>/dev/null | grep 'install ok installed' | awk '{print $4}' | grep -Ei '^(kdegames|kpat|kmahjongg|kmines|ksudoku|palapeli|kajongg|kshisen|kigo|knetwalk|knavalbattle|klickety|ksquares|kiriki|picmi|granatier|kapman|killbots|kolf|konquest|kreversi|kspaceduel|ktuberling|ksnakeduel|lskat|bomber|bovo|kbreakout|ksirk|kfourinline|kbounce|kubrick|libkf5.*games|libkdegames)' | tr '\n' ' '
echo
echo "--- desktop entries mentioning games:"
ls /root/qianyu-build/rootfs/usr/share/applications/ | grep -Ei 'kpat|kmahjongg|kmines|ksudoku|palapeli|kajongg|kshisen|kigo|knetwalk|knavalbattle|klickety|ksquares|kiriki|picmi|granatier|kapman|killbots|kolf|konquest|kreversi|kspaceduel|ktuberling|ksnakeduel|lskat|bomber|bovo|kbreakout|ksirk|kfourinline|kbounce|kubrick|kdegames' | tr '\n' ' '
echo