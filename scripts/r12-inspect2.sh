#!/bin/bash
cd /root/qianyu-build/rootfs || exit 1
echo "---- find about-distro / feedback binaries"
find usr -iname '*about-distro*' -o -iname '*kcm_feedback*' -o -iname '*userfeedback*' 2>/dev/null | grep -v -E 'doc/|/locale/|/l10n/' | head -30
echo "---- kservices5 kcm desktop"
ls usr/share/kservices5 2>/dev/null | grep -i -E 'about|feedback|info' | head
ls usr/share/kservices5 2>/dev/null | head -5
echo "---- grep kcm_about-distro in kservices5 & plasma"
grep -rl -e 'kcm_about-distro' -e 'kcm_feedback' usr/share/kservices5 usr/share/plasma usr/share/applications 2>/dev/null | head -20
echo "---- about distro kcm plugin"
find usr/lib -name 'kcm_about-distro*' -o -name 'kcm_feedback*' | head
ls usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/kcms/systemsettings_qwidgets/ | grep -i -E 'about|feedback'
echo "---- info category kcm desktop files"
grep -rl 'X-KDE-System-Settings-Parent-Category=info\|Parent-Category=about\|kcm_about' usr/share/kservices5 2>/dev/null | head -20
echo "---- pixmaps"
ls usr/share/pixmaps 2>/dev/null | head -40
echo "---- qianyu logo files"
find usr/share -iname '*qianyu*' -maxdepth 4 | head -40
echo "---- python pyqt5 modules"
chroot . /usr/bin/python3 -c 'import PyQt5.QtWidgets, PyQt5.QtSvg; print("ok")' 2>&1 | tail -1
echo "---- gcc/dev?"
ls usr/bin | grep -E '^(g\+\+|gcc|cmake)$' | head
ls usr/include/x86_64-linux-gnu/qt5 2>/dev/null | head -3