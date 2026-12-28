#!/bin/bash
# 将 Live/根文件系统时区改为 Asia/Shanghai（默认中文时区，界面时钟显示北京时间）
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
ln -sfn /usr/share/zoneinfo/Asia/Shanghai $R/etc/localtime
printf 'Asia/Shanghai\n' > $R/etc/timezone
mkdir -p $OV/etc
cp -f /usr/share/zoneinfo/Asia/Shanghai $OV/etc/localtime
printf 'Asia/Shanghai\n' > $OV/etc/timezone
# KDE/Plasma 用户级时区（skel），避免首次进入桌面按 UTC 显示
for f in $R/etc/skel/.config/ktimezonedrc $R/root/.config/ktimezonedrc; do :; done
cat > $R/etc/skel/.config/ktimezonedrc <<'EOF'
[TimeZone]
LocalTimeZone=Asia/Shanghai
TimeZone=Asia/Shanghai
EOF
chmod 644 $R/etc/skel/.config/ktimezonedrc
mkdir -p $OV/etc/skel/.config
cp -f $R/etc/skel/.config/ktimezonedrc $OV/etc/skel/.config/ktimezonedrc
ls -la $R/etc/localtime; cat $R/etc/timezone
echo TZ_DONE