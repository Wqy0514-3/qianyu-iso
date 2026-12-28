#!/bin/bash
R=/root/qianyu-build/rootfs
chroot "$R" qmllint /usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml; echo "qmllint_rc=$?"
ls "$R/usr/share/applications/kcm_feedback.desktop" "$R/usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/kcms/systemsettings/kcm_feedback.so" 2>&1
grep -n 'shortcut' "$R/usr/bin/qianyu" | head -8
ls -la "$R/usr/lib/qianyu/bin/" "$R/usr/share/kservices5/ServiceMenus/" "$R/usr/share/icons/hicolor/256x256/apps/qianyu.png" 2>&1 | tail -8
grep -c 'Noto Sans CJK SC,11' "$R/etc/skel/.config/kdeglobals" "$R/etc/xdg/kdeglobals"
grep -n 'cmd_exe' -A8 "$R/usr/bin/qianyu" | head -14