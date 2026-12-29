#!/bin/bash
cd /root/qianyu-lfs/sources/s6/mingw/root/usr/bin || exit 1
for a in x86_64-w64-mingw32 i686-w64-mingw32; do
  [ -e "$a-gcc-posix" ] && ln -sf "$a-gcc-posix" "$a-gcc"
  [ -e "$a-g++-posix" ] && ln -sf "$a-g++-posix" "$a-g++"
done
ls | grep -E 'mingw32-(gcc|g\+\+)$'