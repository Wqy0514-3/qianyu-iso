#!/bin/bash
# 用原版 Kubuntu live initrd 做外科手术 v2：替换 Plymouth 主题为 qianyu（含 script.so 插件）
set -x
B=/root/qianyu-build
R=$B/rootfs
W=/root/initrd-patch
rm -rf $W && mkdir -p $W
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd 2>&1 | tail -1
file $W/orig-initrd
unmkinitramfs $W/orig-initrd $W/out 2>&1 | tail -1
MAIN=$W/out/main
[ -d "$MAIN" ] || { echo "NO MAIN DIR"; exit 1; }
echo "== original themes & plugins:"
ls $MAIN/usr/share/plymouth/themes/
ls $MAIN/usr/lib/x86_64-linux-gnu/plymouth/
ls -la $MAIN/etc/alternatives/ 2>/dev/null | head

# 替换主题
rm -rf $MAIN/usr/share/plymouth/themes/kubuntu-logo $MAIN/usr/share/plymouth/themes/kubuntu-text
rm -f $MAIN/usr/share/plymouth/themes/text.plymouth
ln -sfn /usr/share/plymouth/themes/text/text.plymouth $MAIN/usr/share/plymouth/themes/text.plymouth 2>/dev/null || true
cp -a $R/usr/share/plymouth/themes/qianyu $MAIN/usr/share/plymouth/themes/
cp -f $R/usr/lib/x86_64-linux-gnu/plymouth/script.so $MAIN/usr/lib/x86_64-linux-gnu/plymouth/script.so
mkdir -p $MAIN/etc/alternatives $MAIN/etc/plymouth
rm -f $MAIN/etc/alternatives/default.plymouth
ln -s /usr/share/plymouth/themes/qianyu/qianyu.plymouth $MAIN/etc/alternatives/default.plymouth
rm -f $MAIN/usr/share/plymouth/themes/default.plymouth
ln -s /etc/alternatives/default.plymouth $MAIN/usr/share/plymouth/themes/default.plymouth
printf '[Daemon]\nTheme=qianyu\nShowDelay=0\nDeviceTimeout=8\n' > $MAIN/etc/plymouth/plymouthd.conf
echo "== rootfs script.so deps present in initrd? =="
ls $MAIN/usr/lib/x86_64-linux-gnu/libply* 2>/dev/null
ls -la $MAIN/etc/alternatives/default.plymouth $MAIN/usr/share/plymouth/themes/default.plymouth
ls -l $MAIN/usr/share/plymouth/themes/qianyu/ $MAIN/usr/lib/x86_64-linux-gnu/plymouth/script.so
cat $MAIN/etc/plymouth/plymouthd.conf

# 重新打包
cd $W/out
rm -f $W/new-initrd
for d in early early2; do
  if [ -d "$d" ]; then ( cd $d && find . -mindepth 1 | cpio -o -H newc -R 0:0 2>/dev/null ) >> $W/new-initrd; fi
done
( cd main && find . -mindepth 1 | cpio -o -H newc -R 0:0 2>/dev/null | zstd -q -19 -T0 -c ) >> $W/new-initrd
ls -lh $W/new-initrd
# 自检
unmkinitramfs $W/new-initrd $W/check 2>&1 | tail -1
ls $W/check/main/usr/share/plymouth/themes/
ls -la $W/check/main/etc/alternatives/default.plymouth
ls -l $W/check/main/usr/lib/x86_64-linux-gnu/plymouth/script.so
cp -f $W/new-initrd $B/iso_tree/casper/initrd
ls -lh $B/iso_tree/casper/initrd
rm -rf $W
echo "=== CASPER INITRD PATCHED v2 ==="