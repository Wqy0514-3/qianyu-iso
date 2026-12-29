#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian
curl -fL -m 120 -o "$D/gyp.deb" "$B/pool/main/g/gyp/gyp_0.16.2-3_all.deb" && echo "got $(stat -c %s "$D/gyp.deb")"
dpkg-deb -c "$D/gyp.deb" | grep -E 'usr/bin/gyp$|dist-packages/gyp/__init__' | head
dpkg-deb -x "$D/gyp.deb" /root/qianyu-lfs/lfs
ls -l /root/qianyu-lfs/lfs/usr/bin/gyp; ls /root/qianyu-lfs/lfs/usr/lib/python3/dist-packages | head
head -1 /root/qianyu-lfs/lfs/usr/bin/gyp