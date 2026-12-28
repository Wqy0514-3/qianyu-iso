#!/bin/bash
L=/root/qianyu-lfs/lfs
ls -l $L/boot/vmlinuz-6.8.12-qianyu $L/usr/lib/systemd/systemd 2>&1
ls /root/qianyu-lfs/sources | wc -l
df -h /root | tail -1
for t in meson ninja cmake pkg-config gcc g++ rustc cargo curl wget git; do printf '%s=%s ' "$t" "$(command -v $t || echo -)"; done; echo
chroot $L /usr/bin/env -i PATH=/usr/bin:/usr/sbin /usr/bin/pkgconf --version 2>&1 | head -1