#!/bin/bash
B=/root/qianyu-build
echo "--- iso_tree"
ls -la "$B/iso_tree"
echo "--- casper"
ls -la "$B/iso_tree/casper" | head -20
echo "--- boot"
find "$B/iso_tree/boot" -maxdepth 3 | head -40
echo "--- disk"
ls -la "$B/iso_tree/.disk" 2>/dev/null
cat "$B/iso_tree/.disk/info" 2>/dev/null; echo
echo "--- md5sum"
head -3 "$B/iso_tree/md5sum.txt"; wc -l "$B/iso_tree/md5sum.txt"
echo "--- el torito"
xorriso -indev "$B/base.iso" -report_el_torito plain 2>/dev/null | head -40
echo "--- as_mkisofs"
xorriso -indev "$B/base.iso" -report_el_torito as_mkisofs 2>/dev/null | head -40
echo "--- grub.cfg"
cat "$B/iso_tree/boot/grub/grub.cfg" 2>/dev/null | head -80
echo "--- loopback.cfg"
cat "$B/iso_tree/boot/grub/loopback.cfg" 2>/dev/null | head -60