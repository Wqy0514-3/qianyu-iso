#!/bin/bash
cd /root/qianyu-build/rootfs || exit 1
echo "=== kpackage kcm_about-distro"
find usr/share/kpackage/kcms/kcm_about-distro -maxdepth 4 | head -30
echo "=== kpackage kcm_feedback"
find usr/share/kpackage/kcms/kcm_feedback -maxdepth 4 | head -30
echo "=== about-distro package files"
for f in $(find usr/share/kpackage/kcms/kcm_about-distro -maxdepth 3 -type f | head -10); do echo "--- $f"; head -120 "$f"; done
echo "=== kubuntu rcfiles"
cat usr/share/kubuntu-default-settings/kf5-settings/kcm-about-distrorc 2>/dev/null
echo "=== dpkg owners"
chroot . dpkg -S /usr/share/kpackage/kcms/kcm_about-distro usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/kcms/kcm_about-distro.so usr/share/applications/kcm_feedback.desktop 2>&1 | head -5