#!/bin/bash
R=/root/qianyu-build/rootfs
H=/tmp/rimehome
rm -rf $R$H
mkdir -p $R$H/.local/share/fcitx5/rime
cp $R/etc/skel/.config/fcitx5/rime/default.custom.yaml $R$H/.local/share/fcitx5/rime/
cp $R/usr/share/rime-data/default.yaml $R$H/.local/share/fcitx5/rime/
chroot $R env HOME=$H rime_deployer --build /usr/share/rime-data $H/.local/share/fcitx5/rime luna_pinyin_simp > /tmp/rime-deploy.log 2>&1
echo "exit=$?"
tail -15 /tmp/rime-deploy.log
find $R$H/.local/share/fcitx5/rime -maxdepth 2 | head -30
du -sh $R$H/.local/share/fcitx5/rime