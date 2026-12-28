R=/root/qianyu-build/rootfs
echo "== rootfs text matches (excluding /usr/share/doc, /usr/lib/python, locales) =="
grep -rIl --exclude-dir=node_modules "qianyu 1\.0\|qianyu-1\.0\|QIANYU_1_0\|QIANYU_VERSION=1\.0\|VERSION_ID=\"1\.0\"\|1\.0 LTS" $R/etc $R/usr/bin $R/usr/lib/qianyu $R/usr/share/qianyu $R/usr/share/plasma $R/usr/share/plymouth $R/usr/share/wallpapers $R/usr/share/color-schemes $R/usr/share/applications $R/usr/share/sddm $R/etc/skel $R/boot/grub/grub.cfg $R/var/lib/AccountsService 2>/dev/null | head -40
echo "== iso_tree matches =="
grep -rIl "1\.0 LTS\|qianyu 1\.0" /root/qianyu-build/iso_tree/boot /root/qianyu-build/iso_tree/.disk /root/qianyu-build/iso_tree/README* /root/qianyu-build/iso_tree/EFI 2>/dev/null | head -20
ls /root/qianyu-build/iso_tree/.disk/ 2>/dev/null; cat /root/qianyu-build/iso_tree/.disk/info 2>/dev/null
echo "== mkisofs args =="
cat /root/qianyu-build/mkisofs.args 2>/dev/null | head -20
echo "== grub.cfg (iso_tree) =="
grep -n "qianyu\|menuentry\|timeout" /root/qianyu-build/iso_tree/boot/grub/grub.cfg | head -20
echo "== build-in-wsl mkiso label =="
grep -n "QIANYU\|Kubuntu\|qianyu\|-V" /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh | head -30