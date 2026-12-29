#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6/fcitx-debs
cd "$D" || exit 1
rm -f libboost-*.deb
for n in iostreams regex system filesystem locale; do
  f="libboost-${n}1.74.0_1.74.0+ds1-21_amd64.deb"
  curl -sS --max-time 120 -o "$f" "$M/pool/main/b/boost1.74/${f//+/%2B}" && echo "OK $f $(stat -c%s "$f")"
done
for f in *.deb; do dpkg-deb -x "$f" /root/qianyu-lfs/lfs || echo "EXTRACT FAIL $f"; done
mkdir -p /root/qianyu-lfs/lfs/etc/ld.so.conf.d
echo "/usr/lib/x86_64-linux-gnu" > /root/qianyu-lfs/lfs/etc/ld.so.conf.d/debian-compat.conf
ls /root/qianyu-lfs/lfs/usr/lib/x86_64-linux-gnu | wc -l
ls /root/qianyu-lfs/lfs/usr/bin/fcitx5 /root/qianyu-lfs/lfs/usr/lib/x86_64-linux-gnu/fcitx5 2>&1 | head -20