#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== text.plymouth reference"
cat $R/usr/share/plymouth/themes/text/text.plymouth
echo "== our qianyu-text.plymouth"
cat $R/usr/share/plymouth/themes/qianyu-text/qianyu-text.plymouth
echo "== initrd plymouth bits"
lsinitramfs /root/qianyu-build/iso_tree/casper/initrd | grep -i 'plymouth' | grep -E '\.so$|default|plymouthd|qianyu' | head -20
echo "== extract default.plymouth & plymouthd.conf from initrd"
W=/tmp/initrd_chk; rm -rf $W; mkdir -p $W; unmkinitramfs /root/qianyu-build/iso_tree/casper/initrd $W 2>/dev/null
ls $W
find $W -maxdepth 3 -name 'default.plymouth' -o -maxdepth 3 -name 'plymouthd.conf' | head
cat $W/main/etc/plymouth/plymouthd.conf 2>/dev/null || cat $W/etc/plymouth/plymouthd.conf 2>/dev/null
ls -l $W/main/usr/share/plymouth/themes/default.plymouth 2>/dev/null || ls -l $W/usr/share/plymouth/themes/default.plymouth 2>/dev/null
ls $W/main/usr/share/plymouth/themes 2>/dev/null || ls $W/usr/share/plymouth/themes 2>/dev/null
rm -rf $W