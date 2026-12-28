#!/bin/bash
B=/root/qianyu-build
W=/tmp/probe-ci
rm -rf $W && mkdir -p $W
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd >/dev/null 2>&1
unmkinitramfs $W/orig-initrd $W/out >/dev/null 2>&1
M=$W/out/main
for f in 15autologin 18hostname 25adduser 40kubuntu_setup; do
  echo "================ $f"
  cat $M/usr/share/initramfs-tools/scripts/casper-bottom/$f 2>/dev/null | head -60
done
echo "== grep qianyu across initrd main (top-level names only):"
grep -rl 'qianyu' $M 2>/dev/null | head -10
echo "== sddm confs in orig initrd main:"
ls -la $M/etc/sddm.conf* $M/etc/sddm.conf.d 2>/dev/null
cat $M/etc/sddm.conf 2>/dev/null
for f in $M/etc/sddm.conf.d/*; do echo "--- $f"; cat "$f"; done 2>/dev/null
rm -rf $W