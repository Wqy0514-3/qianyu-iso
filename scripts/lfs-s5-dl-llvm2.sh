#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl-llvm2.log
: > "$LOG"
get() { # url out
  local url="$1" o="$2" i
  if [ -s "$DST/$o" ] && tar -tf "$DST/$o" >/dev/null 2>&1; then echo "SKIP $o" >> "$LOG"; return 0; fi
  for i in 1 2 3 4 5 6; do
    if curl -fL --connect-timeout 20 -m 1800 -o "$DST/$o.part" "$url" >> "$LOG" 2>&1; then
      if tar -tf "$DST/$o.part" >/dev/null 2>&1; then mv -f "$DST/$o.part" "$DST/$o"; echo "OK $o $(stat -c %s "$DST/$o")" >> "$LOG"; return 0; fi
    fi
    rm -f "$DST/$o.part"; echo "retry $o #$i" >> "$LOG"; sleep 4
  done
  return 1
}
M=https://mirrors.tuna.tsinghua.edu.cn/debian/pool/main
get "$M/c/cmake/cmake_3.31.6.orig.tar.gz" cmake-src.tar.gz
echo "CMAKE-DONE $?" >> "$LOG"
get "$M/l/llvm-toolchain-19/llvm-toolchain-19_19.1.7.orig.tar.xz" llvm-src.tar.xz
echo "LLVM-DONE $?" >> "$LOG"
ls -l "$DST" | grep -E "cmake|llvm" >> "$LOG"