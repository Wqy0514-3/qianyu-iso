#!/bin/bash
# 用原版 Kubuntu live initrd 做外科手术：只替换 Plymouth 主题为 qianyu，保留 casper 等全部 live 引导逻辑
set -x
B=/root/qianyu-build
R=$B/rootfs
W=/root/initrd-patch
rm -rf $W && mkdir -p $W
# 1) 从 base.iso 提取原版 live initrd
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd 2>&1 | tail -2
ls -l $W/orig-initrd
file $W/orig-initrd
# 2) 解包
unmkinitramfs $W/orig-initrd $W/out 2>&1 | tail -2
ls $W/out
du -sh $W/out/*
MAIN=$W/out/main
[ -d "$MAIN" ] || MAIN=$W/out
ls $MAIN/etc/plymouth 2>/dev/null
ls $MAIN/usr/share/plymouth/themes 2>/dev/null
ls -l $MAIN/etc/alternatives/default.plymouth 2>/dev/null
# 3) 替换主题
mkdir -p $MAIN/usr/share/plymouth/themes
rm -rf $MAIN/usr/share/plymouth/themes/kubuntu-logo $MAIN/usr/share/plymouth/themes/kubuntu-text
cp -a $R/usr/share/plymouth/themes/qianyu $MAIN/usr/share/plymouth/themes/
ln -sfn /usr/share/plymouth/themes/qianyu/qianyu.plymouth $MAIN/etc/alternatives/default.plymouth
ln -sfn /etc/alternatives/default.plymouth $MAIN/usr/share/plymouth/themes/default.plymouth
mkdir -p $MAIN/etc/plymouth
cat > $MAIN/etc/plymouth/plymouthd.conf <<'EOF'
[Daemon]
Theme=qianyu
ShowDelay=0
DeviceTimeout=8
EOF
ls -l $MAIN/usr/lib/x86_64-linux-gnu/plymouth/script.so $MAIN/usr/share/plymouth/themes/qianyu/
grep -n Theme $MAIN/etc/plymouth/plymouthd.conf
# 4) 重新打包（early 微码 newc 不压缩 + main 用 zstd）
cd $W/out
rm -f $W/new-initrd
for d in early early2; do
  if [ -d "$d" ]; then ( cd $d && find . -mindepth 1 | cpio -o -H newc -R 0:0 2>/dev/null ) >> $W/new-initrd; fi
done
( cd main && find . -mindepth 1 | cpio -o -H newc -R 0:0 2>/dev/null | zstd -q -19 -T0 -c ) >> $W/new-initrd
ls -lh $W/new-initrd
# 5) 校验新 initrd 可解析且包含 qianyu 主题
unmkinitramfs $W/new-initrd $W/check 2>&1 | tail -1
ls $W/check/main/usr/share/plymouth/themes/ 2>/dev/null
readlink $W/check/main/etc/alternatives/default.plymouth 2>/dev/null
cp -f $W/new-initrd $B/iso_tree/casper/initrd
ls -lh $B/iso_tree/casper/initrd
rm -rf $W
echo "=== CASPER INITRD PATCHED ==="