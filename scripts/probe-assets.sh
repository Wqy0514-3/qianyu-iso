#!/bin/bash
stat -c %s /root/qianyu-build/base.iso
date
echo "--- tools"
which python3 convert rsvg-convert inkscape 2>&1
python3 -c 'import PIL; print("PIL", PIL.__version__)' 2>&1 | tail -1
echo "--- qianyu image assets in rootfs"
find /root/qianyu-build/rootfs/usr/share -maxdepth 5 \( -iname '*qianyu*.png' -o -iname '*qianyu*.svg' \) 2>/dev/null | head -20
echo "--- telemetry-ish packages installed"
chroot /root/qianyu-build/rootfs dpkg-query -W -f='${Status} ${Package}\n' 2>/dev/null | grep 'install ok installed' | awk '{print $4}' | grep -Ei 'ubuntu-report|apport|whoopsie|popularity|kuserfeedback|kdeconnect|plasma-welcome|ubuntu-advantage|snapd|update-notifier|motd-news|geoclue|spice-vdagent' | tr '\n' ' '
echo