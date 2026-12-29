#!/bin/bash
B=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6
for spec in "pool/main/x/xtrans" "pool/main/libp/libpthread-stubs" "pool/main/x/xorg-sgml-doctools"; do
  echo "== $spec =="
  curl -sL -m 20 "$B/$spec/" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//;s/"//' | sort -uV | tail -3
done