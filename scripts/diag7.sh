R=/root/qianyu-build/rootfs
echo "== grep 1.0.0 =="
grep -rIl "1\.0\.0" $R/etc/os-release $R/etc/lsb-release $R/etc/qianyu $R/usr/bin/qianyu $R/etc/calamares $R/usr/lib/qianyu $R/etc/skel 2>/dev/null | head
grep -rn "1\.0\.0" $R/etc/os-release $R/etc/lsb-release $R/etc/qianyu/qianyu.conf $R/usr/bin/qianyu 2>/dev/null | head
echo "== os-release =="
cat $R/etc/os-release
echo "== where 1.0 LTS / 1.0 appears =="
grep -rIn "1\.0 LTS\|qianyu 1\.0\|QIANYU_1_0\|1\.0-amd64" $R/etc $R/usr/lib/qianyu $R/usr/share/qianyu $R/usr/share/plasma/look-and-feel $R/usr/share/plymouth $R/usr/share/calamares $R/boot/grub/grub.cfg $R/usr/bin/qianyu 2>/dev/null | grep -v "^Binary" | cut -c1-160 | head -40
echo "== scripts dir =="
ls /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts | head -80