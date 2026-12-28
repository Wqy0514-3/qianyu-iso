#!/bin/bash
cd /root/qianyu-build/rootfs || exit 1
for f in usr/share/applications/qianyu-*.desktop; do echo "== $f"; cat "$f"; echo; done
echo ---toolkits---
ls usr/bin | grep -E '^(python3|kdialog|zenity|qml|qmlscene|qml6|systemsettings)'
ls usr/lib/x86_64-linux-gnu | grep -i -E 'libQt5Widgets|libKF5KCMUtils|libKF5CoreAddons' | head
chroot . /usr/bin/python3 -c 'import PyQt5; print("pyqt5 ok")' 2>&1 | head -2
ls usr/lib/x86_64-linux-gnu/qt5/plugins/ 2>/dev/null | head -30
echo ---- kcm plugins
find usr/lib/x86_64-linux-gnu/qt5/plugins -iname '*kcm*' | head -40
echo ---- about-distro files
ls -la usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/kcms/systemsettings/kcm_about-distro.so usr/lib/x86_64-linux-gnu/qt5/plugins/kf5/kcm/kcm_about-distro.so 2>/dev/null
find usr -name '*about-distro*' -o -name '*feedback*' | head -40
echo ---- pixmaps logo
ls usr/share/pixmaps 2>/dev/null | head -30
ls usr/share/icons/hicolor/256x256/apps | grep -i -E 'qianyu|distributor|kubuntu|lubuntu' | head