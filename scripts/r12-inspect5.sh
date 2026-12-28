#!/bin/bash
cd /root/qianyu-build/rootfs || exit 1
echo "=== plasma core qml"; ls usr/lib/x86_64-linux-gnu/qt5/qml/org/kde/plasma/ 2>/dev/null | head; ls usr/lib/x86_64-linux-gnu/qt5/qml/org/kde/kirigami2 2>/dev/null | head -3
echo "=== plasma executable engine"; find usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/dataengine -iname '*executable*' 2>/dev/null | head -3
echo "=== qianyu version output"; chroot . /usr/bin/qianyu version 2>&1 | head -3; chroot . /usr/bin/qianyu info 2>&1 | head -8
echo "=== svg convert tools"; which rsvg-convert inkscape convert magick python3 2>/dev/null; python3 -c 'import PIL; print("PIL", PIL.__version__)' 2>&1 | head -1
echo "=== qianyu.svg head"; head -c 600 usr/share/icons/hicolor/scalable/apps/qianyu.svg; echo
echo "=== grep 用户反馈 whole rootfs (filtered)"; grep -rIl '用户反馈' usr/share/applications usr/share/kpackage usr/share/plasma usr/share/kservices5 etc usr/share/qianyu usr/bin usr/lib/qianyu 2>/dev/null | head
echo "=== kubuntu-default-settings"; ls usr/share/kubuntu-default-settings/kf5-settings/ 2>/dev/null | head -20
echo "=== qianyu.conf"; cat etc/qianyu/qianyu.conf