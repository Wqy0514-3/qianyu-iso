#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian
curl -fL -m 60 -o "$D/xtrans-1.6.0.tar.gz" "$B/pool/main/x/xtrans/xtrans_1.6.0.orig.tar.gz"
curl -fL -m 60 -o "$D/libpthread-stubs-0.5.tar.gz" "$B/pool/main/libp/libpthread-stubs/libpthread-stubs_0.5.orig.tar.gz"
ls -l "$D"/xtrans* "$D"/libpthread*
tar -tf "$D/xtrans-1.6.0.tar.gz" >/dev/null && echo xtrans-ok
tar -tf "$D/libpthread-stubs-0.5.tar.gz" >/dev/null && echo pth-ok