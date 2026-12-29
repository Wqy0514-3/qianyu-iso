#!/bin/bash
set -u
M=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6/fcitx-debs
cd "$D" || exit 1
f=$(curl -s --max-time 30 "$M/pool/main/j/json-c/" | grep -oE 'libjson-c5_[^"]+amd64\.deb' | sed 's/%2B/+/g' | sort -u | head -3)
echo "candidates: $f"
pick=$(echo "$f" | grep -E '_0\.17' | head -1); [ -z "$pick" ] && pick=$(echo "$f" | head -1)
curl -sS --max-time 120 -o "$pick" "$M/pool/main/j/json-c/${pick//+/%2B}" && dpkg-deb -x "$pick" /root/qianyu-lfs/lfs && echo "OK $pick $(stat -c%s "$pick")"
L=/root/qianyu-lfs/lfs
cp -f "$L/usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/immodules/im-fcitx5.so" "$L/usr/lib/gtk-3.0/3.0.0/immodules/"
ls "$L/usr/bin/" | grep -i "immodules\|query-im"