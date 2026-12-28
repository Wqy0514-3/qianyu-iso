#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== default.plymouth"
ls -l $R/usr/share/plymouth/themes/default.plymouth $R/etc/alternatives/default.plymouth 2>&1
echo "== plymouthd.conf"
cat $R/etc/plymouth/plymouthd.conf 2>&1
echo "== kubuntu-text theme"
ls -l $R/usr/share/plymouth/themes/kubuntu-text $R/usr/share/plymouth/themes/kubuntu-logo 2>&1
echo "== initramfs plymouth config"
grep -rn "FRAMEBUFFER\|SPLASH" $R/etc/initramfs-tools/conf.d/ 2>/dev/null
echo "== calamares bootloader conf"
cat $R/etc/calamares/modules/bootloader.conf 2>/dev/null | head -40
echo "== calamares grub template files"
find $R/etc/calamares -iname '*grub*' -o -iname '*boot*' | head
echo "== iso grub.cfg kernel lines"
grep -n 'linux\|append' /root/qianyu-build/iso_tree/boot/grub/grub.cfg | head -8
echo "== sddm conf theme"
grep -rn 'Theme\|Current' $R/etc/sddm.conf $R/etc/sddm.conf.d/ 2>/dev/null | head
echo "== kubuntu strings in visible places"
grep -rn -i 'kubuntu' $R/etc/calamares/branding/ 2>/dev/null | head -8