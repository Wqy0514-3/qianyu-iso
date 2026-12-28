#!/bin/bash
mkdir -p /root/wlsrc
cd /root/wlsrc
tar -xJf /root/qianyu-lfs/sources/s5/wayland-1.23.1.tar.xz 2>/dev/null || true
C=$(find /root/wlsrc -name connection.c | head -1)
S=$(find /root/wlsrc -name wayland-server.c | head -1)
echo "connection=$C"
echo "== invalid arguments context =="
grep -n -B 30 "invalid arguments for" "$C" | head -60
echo "== display_sync =="
grep -n -A 25 "^display_sync" "$S" | head -40