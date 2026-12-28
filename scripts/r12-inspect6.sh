#!/bin/bash
R=/root/qianyu-build/rootfs
ls $R/usr/lib/x86_64-linux-gnu/qt5/qml/org/kde/kirigami.2/ | grep -i -E 'shadow|Selectable'
ls -la $R/etc/xdg/kcm-about-distrorc $R/usr/share/kubuntu-default-settings/kf5-settings/kcm-about-distrorc 2>&1
wc -l $R/usr/bin/qianyu $R/usr/bin/qianyu-waydroid-ui
grep -n -E '^(cmd_|apk|exe)' $R/usr/bin/qianyu | head -60
echo "=== tools"
ls $R/usr/bin | grep -E '^(wine|waydroid|unzip|adb|aapt|notify-send|gio|xdg-mime|gtk-launch|update-desktop-database|kdialog|xmessage)$'
echo "=== wine dirs"
ls $R/usr/bin | grep -i wine | head
echo "=== mimeapps (etc/xdg)"
cat $R/etc/xdg/mimeapps.list 2>/dev/null | head -60
echo "=== skel mimeapps"
cat $R/etc/skel/.config/mimeapps.list 2>/dev/null | head -40
echo "=== desktop dir"
cat $R/etc/skel/.config/user-dirs.dirs
ls -la "$R/etc/skel/桌面/"
echo "=== firstlogin"
cat $R/usr/lib/qianyu/qianyu-firstlogin.sh | head -80