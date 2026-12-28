#!/bin/bash
B=/root/qianyu-build
W=/tmp/probe-ci
rm -rf $W && mkdir -p $W
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd >/dev/null 2>&1
unmkinitramfs $W/orig-initrd $W/out >/dev/null 2>&1
echo "== casper conf in initrd:"
cat $W/out/main/etc/casper.conf 2>/dev/null | grep -v '^#' | grep -v '^$'
ls $W/out/main/etc/casper.conf 2>/dev/null
echo "== qianyu strings in initrd main/etc:"
grep -rl 'qianyu' $W/out/main/etc 2>/dev/null | head -5
echo "== rootfs /etc/hostname & casper.conf:"
cat $B/rootfs/etc/hostname
grep -v '^#' $B/rootfs/etc/casper.conf | grep -v '^$'
echo "== rootfs passwd users uid>=1000:"
awk -F: '$3>=1000 && $3<65000 {print $1,$3,$6,$7}' $B/rootfs/etc/passwd
rm -rf $W