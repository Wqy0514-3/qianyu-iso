#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== /etc/default/grub.d"
ls $R/etc/default/grub.d/ 2>/dev/null && cat $R/etc/default/grub.d/* 2>/dev/null | head -30
echo "== branding.desc (name/bootloader lines)"
grep -n -i 'name\|bootloader\|version\|distro' $R/etc/calamares/branding/kubuntu/branding.desc | head -20
echo "== grubcfg.conf"
cat $R/etc/calamares/modules/grubcfg.conf 2>/dev/null | head -20
echo "== /boot files (initrd/vmlinuz)"
ls -lh $R/boot/ | head -12
echo "== iso_tree casper"
ls -lh /root/qianyu-build/iso_tree/casper/ | head
echo "== build-in-wsl.sh repack/mkiso excerpt (initrd/casper copy)"
sed -n '/^repack()/,/^}/p;/^mkiso()/,/^}/p' /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh | head -60