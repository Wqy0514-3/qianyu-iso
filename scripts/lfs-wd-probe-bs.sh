#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/dl
for x in libglibutil libgbinder libgbinder-radio; do
  echo "== $x"
  tar -tzf "$D/$x-src.tar.gz" | grep -E "^$x/(Makefile|meson.build|configure|CMakeLists.txt)" | head -6
done
echo "== gbinder-python =="
ls /root/qianyu-lfs/sources/s6/waydroid/dl/gbinder-python 2>/dev/null | head