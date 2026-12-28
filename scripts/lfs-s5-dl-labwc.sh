#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/l/labwc
f=labwc_0.8.3.orig.tar.gz
for i in 1 2 3 4 5; do
  if curl -fL --connect-timeout 20 -m 300 -o "$DST/labwc.tar.gz" "$B/$f" 2>/dev/null && tar -tf "$DST/labwc.tar.gz" >/dev/null 2>&1; then
    echo "OK $f $(stat -c %s "$DST/labwc.tar.gz")"; tar -tf "$DST/labwc.tar.gz" | head -1; exit 0
  fi
  rm -f "$DST/labwc.tar.gz"; sleep 2
done
echo FAIL