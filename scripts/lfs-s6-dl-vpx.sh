#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian
curl -fL -m 200 -o "$D/libvpx-1.12.0.tar.gz" "$B/pool/main/libv/libvpx/libvpx_1.12.0.orig.tar.gz" && echo "vpx $(stat -c %s "$D/libvpx-1.12.0.tar.gz")"
curl -fL -m 200 -o "$D/libevent-2.1.12.tar.gz" "$B/pool/main/libe/libevent/libevent_2.1.12-stable.orig.tar.gz" && echo "event $(stat -c %s "$D/libevent-2.1.12.tar.gz")"
for f in libvpx-1.12.0.tar.gz libevent-2.1.12.tar.gz nss-3.134.tar.gz nspr-4.41.tar.gz; do tar -tf "$D/$f" >/dev/null 2>&1 && echo "good $f $(tar -tf "$D/$f" | head -1)" || echo "BAD $f"; done
rm -f "$D/nss-3.135.tar.gz" "$D/nspr-4.41.tar.gz.1" 2>/dev/null
ls -la "$D" | grep -E "nss|nspr|vpx|libevent"