#!/bin/bash
# 预部署 Rime（luna_pinyin_simp 朙月拼音·简化字）到 /etc/skel/.local/share/fcitx5/rime，避免新用户首次登录时 fcitx5-rime 现场编译词典并弹出英文提示
R=/root/qianyu-build/rootfs
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null || true; done
chroot $R env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends librime-bin 2>&1 | tail -2
H=/tmp/rimehome
rm -rf $R$H
mkdir -p $R$H/.local/share/fcitx5/rime
cp $R/etc/skel/.config/fcitx5/rime/default.custom.yaml $R$H/.local/share/fcitx5/rime/
chroot $R env HOME=$H rime_deployer --build /usr/share/rime-data $H/.local/share/fcitx5/rime luna_pinyin_simp 2>&1 | tail -5
echo "build exit=$?"
ls $R$H/.local/share/fcitx5/rime | head -20
mkdir -p $R/etc/skel/.local/share/fcitx5
cp -a $R$H/.local/share/fcitx5/rime $R/etc/skel/.local/share/fcitx5/
chown -R 1000:1000 $R/etc/skel/.local/share/fcitx5 2>/dev/null || true
rm -rf $R$H
du -sh $R/etc/skel/.local/share/fcitx5/rime