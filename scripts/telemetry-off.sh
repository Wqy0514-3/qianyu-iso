#!/bin/bash
# 隐私与“不向其他服务器发送数据”：移除遥测/上报/位置/远程互联组件，关掉 Ubuntu 的网络 motd 与固件检查
set -x
R=/root/qianyu-build/rootfs
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null; done

chroot $R env DEBIAN_FRONTEND=noninteractive apt-get purge -y \
  plasma-welcome kdeconnect apport apport-kde apport-symptoms apport-core-dump-handler python3-apport \
  whoopsie whoopsie-preferences kde-config-whoopsie libwhoopsie0 libwhoopsie-preferences0 geoclue-2.0 2>&1 | tail -6

# 关闭崩溃上报与线上 motd / 固件联网检查
mkdir -p $R/etc/default
sed -i 's/^ENABLED=.*/ENABLED=0/' $R/etc/default/apport 2>/dev/null || echo 'ENABLED=0' > $R/etc/default/apport
[ -f $R/etc/default/motd-news ] && sed -i 's/^ENABLED=.*/ENABLED=0/' $R/etc/default/motd-news
for s in $R/etc/update-motd.d/*; do
  b=$(basename "$s")
  [ "$b" = "00-header" ] && continue
  chmod -x "$s" 2>/dev/null || true
done
rm -f $R/etc/xdg/autostart/org.kde.kdeconnect.daemon.desktop
chroot $R systemctl disable fwupd-refresh.timer motd-news.timer 2>&1 | tail -3
chroot $R systemctl mask fwupd-refresh.timer 2>&1 | tail -1
chroot $R systemctl disable apport.service 2>&1 | tail -1 || true

echo "== leftovers check"
chroot $R dpkg-query -W -f='${Status} ${Package}\n' 2>/dev/null | grep 'install ok installed' | awk '{print $4}' | grep -Ei 'apport|whoopsie|kdeconnect|plasma-welcome|geoclue' || echo CLEAN
ls $R/etc/update-motd.d/ -l | awk '{print $1, $NF}'