#!/bin/bash
B=https://mirrors.tuna.tsinghua.edu.cn/debian
f=$(curl -sL -m 25 "$B/pool/main/i/iso-codes/" | grep -oE 'iso-codes_[0-9.]+-1_all\.deb' | sort -uV | tail -1)
echo "pick=$f"
curl -fL -m 120 -o /root/qianyu-lfs/sources/s6/iso-codes.deb "$B/pool/main/i/iso-codes/$f" && echo "got $(stat -c %s /root/qianyu-lfs/sources/s6/iso-codes.deb)"
dpkg-deb -x /root/qianyu-lfs/sources/s6/iso-codes.deb /root/qianyu-lfs/lfs
ls /root/qianyu-lfs/lfs/usr/share/iso-codes 2>/dev/null | head -3
find /root/qianyu-lfs/lfs -name 'iso-codes.pc' 2>/dev/null