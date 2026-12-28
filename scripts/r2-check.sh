B=/root/qianyu-build
sed -i 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' $B/iso_tree/boot/grub/grub.cfg $B/iso_tree/boot/grub/loopback.cfg
grep -rn "qianyu 1\." $B/iso_tree/boot/grub/grub.cfg $B/iso_tree/boot/grub/loopback.cfg | head -10
echo "== leftover rootfs 1.0 LTS =="
R=$B/rootfs
grep -rIl "qianyu 1\.0\|1\.0 LTS" $R/etc $R/usr/share/qianyu $R/usr/lib/qianyu $R/usr/bin/qianyu $R/usr/share/plasma/look-and-feel $R/usr/share/plymouth $R/usr/share/wallpapers $R/usr/share/calamares $R/usr/share/icons 2>/dev/null | grep -v '/etc/ssl' | head -20 || true
echo "== CRLF check =="
grep -rlI $'\r' $R/etc/qianyu $R/etc/skel $R/usr/share/qianyu $R/etc/systemd/resolved.conf.d $R/usr/bin/qianyu $R/usr/lib/qianyu 2>/dev/null | head -10 || true
echo "== other 1.0 in iso_tree (excluding squashfs) =="
grep -rIn "1\.0 LTS\|qianyu-1\.0" $B/iso_tree --exclude='*.squashfs' --exclude='initrd' --exclude='vmlinuz' --exclude='*.efi' 2>/dev/null | head -10 || true