#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/w/wayland-protocols
for f in wayland-protocols_1.44.orig.tar.xz wayland-protocols_1.47.orig.tar.xz wayland-protocols_1.50.orig.tar.xz; do
  for i in 1 2 3; do
    if curl -fL --connect-timeout 20 -m 300 -o "$DST/wayland-protocols-new.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/wayland-protocols-new.tar.xz" >/dev/null 2>&1; then
      echo "OK $f $(stat -c %s "$DST/wayland-protocols-new.tar.xz")"; tar -tf "$DST/wayland-protocols-new.tar.xz" | head -1; exit 0
    fi
    rm -f "$DST/wayland-protocols-new.tar.xz"; sleep 2
  done
done
echo FAIL