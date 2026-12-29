#!/bin/bash
R=/root/qianyu-build/rootfs
echo "--- apply-theme"
cat "$R/usr/local/bin/qianyu-apply-theme"
echo "--- autostart"
cat "$R/etc/xdg/autostart/qianyu-colorscheme.desktop"
echo "--- wallpaper files"
ls -la "$R/usr/share/wallpapers/qianyu/contents/images/"
echo "--- templates"
ls "$R/etc/qianyu/templates/"
grep -rn 'wallpaper\|Image=' "$R/etc/qianyu/templates/" "$R/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null | head -12
echo "--- defaults"
head -50 "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"
echo "--- layout js"
grep -n 'wallpaper\|Image' "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/layouts/org.kde.plasma.desktop-layout.js" | head -10