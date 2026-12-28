#!/bin/bash
# 重试下载 mako（mesa 构建所需 Python 模块）
DST=/root/qianyu-lfs/sources/s5
for i in 1 2 3 4 5; do
  if curl -fL --connect-timeout 20 -m 180 -o "$DST/mako-src.tar.gz" "https://deb.debian.org/debian/pool/main/m/mako/mako_1.3.10.orig.tar.gz" 2>/dev/null && tar -tf "$DST/mako-src.tar.gz" >/dev/null 2>&1; then
    echo "mako OK $(stat -c %s "$DST/mako-src.tar.gz")"; exit 0
  fi
  rm -f "$DST/mako-src.tar.gz"; sleep 3
done
echo "mako FAIL"