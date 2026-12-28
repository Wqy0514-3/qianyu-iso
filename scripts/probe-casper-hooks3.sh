#!/bin/bash
B=/root/qianyu-build
W=/tmp/probe-ci
rm -rf $W && mkdir -p $W
xorriso -osirrox on -indev $B/base.iso -extract /casper/initrd $W/orig-initrd >/dev/null 2>&1
unmkinitramfs $W/orig-initrd $W/out 2>/dev/null
M=$W/out/main
ls $M/scripts/casper-bottom | head -60
for f in 15autologin 18hostname 25adduser 40kubuntu_setup; do
  echo "================ $f"
  sed -n '1,70p' $M/scripts/casper-bottom/$f 2>/dev/null
done
echo "================ casper.conf"
grep -v '^#' $M/etc/casper.conf | grep -v '^$'
rm -rf $W