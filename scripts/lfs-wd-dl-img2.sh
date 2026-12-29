#!/bin/bash
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/img
mkdir -p "$D"; cd "$D"
rm -f system.zip vendor.zip dl_system.zip.log status.txt
U=https://mirrors.tuna.tsinghua.edu.cn/archlinuxcn/x86_64/waydroid-image-20.0_20260927-1-x86_64.pkg.tar.zst
which zstd tar python3
ls -la "$U" 2>/dev/null
curl -fL --retry 3 --max-time 1800 -o waydroid-image.pkg.tar.zst "$U" && echo DL-OK && ls -la waydroid-image.pkg.tar.zst
tar --zstd -tvf waydroid-image.pkg.tar.zst 2>/dev/null | head -20 || tar -tvf waydroid-image.pkg.tar.zst | head -20
echo IMGDL-DONE