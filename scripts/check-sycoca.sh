#!/bin/bash
ROOTFS=/root/qianyu-build/rootfs
for d in dev proc sys run; do mountpoint -q "$ROOTFS/$d" || mount --bind "/$d" "$ROOTFS/$d"; done
ls -la "$ROOTFS/usr/bin/kbuildsycoca5" "$ROOTFS/usr/bin/kded5" 2>&1
echo "== desktop file sample =="
head -12 "$ROOTFS/usr/share/applications/org.kde.konsole.desktop"
echo "== run kbuildsycoca5 in chroot =="
chroot "$ROOTFS" env HOME=/root XDG_RUNTIME_DIR=/run/user/0 LANG=zh_CN.UTF-8 QT_QPA_PLATFORM=offscreen /usr/bin/kbuildsycoca5 --noincremental 2>&1 | tail -20
echo "exit=$?"
ls -la "$ROOTFS/root/.cache/" 2>/dev/null | head
for d in run sys proc dev; do mountpoint -q "$ROOTFS/$d" && umount "$ROOTFS/$d"; done