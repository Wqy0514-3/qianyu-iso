#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6/fcitx-debs
cd "$D" || exit 1
f=libjson-c5_0.16-2_amd64.deb
curl -sS --max-time 120 -o "$f" "$M/pool/main/j/json-c/$f" && dpkg-deb -x "$f" /root/qianyu-lfs/lfs && echo "OK $f $(stat -c%s "$f")"
ls /root/qianyu-lfs/lfs/usr/lib/x86_64-linux-gnu/libjson-c.so*