#!/bin/bash
R=/root/qianyu-build/rootfs
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null || true; done
echo "=== purge leftover game libs"
chroot $R apt-get purge -y libfreecell-solver0 libkf5kmahjongglib5 2>&1 | tail -3
echo "=== rime deployer debug"
H=/tmp/rh
rm -rf $R$H; mkdir -p $R$H/.local/share/fcitx5/rime
cp $R/etc/skel/.config/fcitx5/rime/default.custom.yaml $R$H/.local/share/fcitx5/rime/
cp $R/usr/share/rime-data/default.yaml $R$H/.local/share/fcitx5/rime/
chroot $R env HOME=$H /usr/bin/rime_deployer --build /usr/share/rime-data $H/.local/share/fcitx5/rime > /tmp/rd.log 2>&1
echo "rc=$?"
cat /tmp/rd.log | head -30
find $R$H -type f | head -30
echo "=== locate rime binaries/libs"
ls $R/usr/bin | grep -i rime
ls $R/usr/lib/x86_64-linux-gnu/ | grep -i rime | head
echo "=== KRunner zh_CN translations"
grep -rl "krunner" $R/usr/share/locale/zh_CN/LC_MESSAGES/ 2>/dev/null | head -5
ls $R/usr/share/locale/zh_CN/LC_MESSAGES/ 2>/dev/null | grep -Ei 'plasma|krunner|kcm' | head -10
echo "=== locale files"
cat $R/etc/default/locale 2>/dev/null
ls $R/etc/environment.d/ 2>/dev/null
cat $R/etc/environment.d/*qianyu* 2>/dev/null