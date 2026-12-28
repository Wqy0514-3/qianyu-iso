#!/bin/bash
cd /root/qianyu-build/rootfs || exit 1
echo "=== tail main.qml"
sed -n '120,400p' usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml
echo "=== qianyu logos"
find usr/share/icons usr/share/qianyu usr/share/pixmaps -iname '*qianyu*' 2>/dev/null | head -20
echo "=== 1.0.0 occurrences in key dirs"
grep -rIl '1\.0\.0' etc/qianyu usr/share/qianyu usr/bin/qianyu usr/lib/qianyu etc/os-release etc/lsb-release usr/lib/os-release 2>/dev/null | head -20
echo "=== settings cache / kcm cache"
ls etc/skel/.config 2>/dev/null
ls etc/xdg 2>/dev/null | head -30
ls usr/share/qianyu 2>/dev/null