#!/bin/bash
B=/root/qianyu-build
echo "== iso_tree boot files"
find $B/iso_tree -maxdepth 4 \( -name 'grub.cfg' -o -name 'txt.cfg' -o -name 'loopback.cfg' -o -name 'isolinux.cfg' \) 2>/dev/null
for f in $(find $B/iso_tree -maxdepth 4 \( -name 'grub.cfg' -o -name 'txt.cfg' -o -name 'loopback.cfg' -o -name 'isolinux.cfg' \) 2>/dev/null); do
  echo "--- $f (kubuntu/qianyu/menu lines):"
  grep -n -i 'kubuntu\|qianyu\|menuentry\|^title\|^label\|^menu ' "$f" | head -25
done
echo "== .disk/info"
cat $B/iso_tree/.disk/info 2>/dev/null
echo "== rootfs os-release"
cat $B/rootfs/etc/os-release
echo "== rootfs /etc/default/grub"
grep -n -i 'distributor\|timeout\|title\|theme' $B/rootfs/etc/default/grub 2>/dev/null
echo "== rootfs grub.cfg entries"
grep -n 'menuentry\|^submenu' $B/rootfs/boot/grub/grub.cfg 2>/dev/null | head -8
echo "== grub theme files"
ls $B/rootfs/usr/share/grub 2>/dev/null | head; ls $B/rootfs/boot/grub/themes 2>/dev/null
echo "== plymouth"
ls $B/rootfs/usr/share/plymouth/themes 2>/dev/null
cat $B/rootfs/etc/plymouth/plymouthd.conf 2>/dev/null
echo "== mkisofs.args"
cat $B/mkisofs.args 2>/dev/null | head -20
echo "== mkiso volume id in build script"
grep -n '\-V\|volid\|isoinfo' /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh | head