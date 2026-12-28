#!/bin/bash
R=/root/qianyu-build/rootfs
ls -la $R/boot/ | grep -v memtest
echo "== lib/modules"
ls $R/lib/modules/ 2>/dev/null
echo "== initrd type"
file /root/qianyu-build/iso_tree/casper/initrd
echo "== tools in WSL host"
which cpio zstd lsinitramfs unmkinitramfs 2>&1
echo "== initrd head bytes"
head -c 64 /root/qianyu-build/iso_tree/casper/initrd | od -c | head -4
echo "== vmlinuz compare"
ls -l /root/qianyu-build/iso_tree/casper/vmlinuz $R/boot/vmlinuz* 2>&1
md5sum /root/qianyu-build/iso_tree/casper/vmlinuz $R/boot/vmlinuz-* 2>/dev/null