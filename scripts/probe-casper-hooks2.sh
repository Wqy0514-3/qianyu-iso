#!/bin/bash
B=/root/qianyu-build
W=/tmp/probe-ci
rm -rf $W && mkdir -p $W
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd >/dev/null 2>&1
unmkinitramfs $W/orig-initrd $W/out 2>/dev/null
echo "== top:"; ls $W/out; ls $W/out/main | head -30
echo "== find casper:"
find $W/out -iname '*casper*' -maxdepth 6 2>/dev/null | head -30
echo "== find adduser/hostname/autologin scripts:"
find $W/out -path '*initramfs-tools/scripts*' -name '*hostname*' -o -path '*initramfs-tools/scripts*' -name '*autologin*' -o -path '*initramfs-tools/scripts*' -name '*adduser*' 2>/dev/null | head
echo "== list scripts dir:"
ls $W/out/main/usr/share/initramfs-tools/scripts/ 2>/dev/null | head -30
ls $W/out/main/usr/share/initramfs-tools/scripts/casper-bottom 2>/dev/null | head -5
echo "== scripts in our patched iso_tree initrd:"
mkdir -p $W/cur && unmkinitramfs $B/iso_tree/casper/initrd $W/cur 2>/dev/null
ls $W/cur/main/usr/share/initramfs-tools/scripts/casper-bottom 2>/dev/null | head -60
grep -rl 'qianyu' $W/cur/main 2>/dev/null | head -20
rm -rf $W