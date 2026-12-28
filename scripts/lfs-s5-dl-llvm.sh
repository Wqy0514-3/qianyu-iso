#!/bin/bash
# 下载 LLVM 源码（Debian llvm-toolchain-19/20 pool）与 cmake 源码
DST=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl-llvm.log
: > "$LOG"
list() {
  local dir="$1" out="/tmp/pool_llvm.html" code
  for i in 1 2 3 4 5 6; do
    rm -f "$out"
    code=$(curl -sL --connect-timeout 15 -m 60 -o "$out" -w "%{http_code}" "https://deb.debian.org/debian/pool/main/$dir/" 2>/dev/null)
    [ "$code" = "200" ] && return 0
    sleep 3
  done
  return 1
}
dl() { # dir regex out
  local dir="$1" pat="$2" o="$3" f
  if [ -s "$DST/$o" ] && tar -tf "$DST/$o" >/dev/null 2>&1; then echo "SKIP $o" >> "$LOG"; return 0; fi
  list "$dir" || { echo "NOLIST $dir" >> "$LOG"; return 1; }
  echo "== $dir" >> "$LOG"; grep -oE 'href="[^"]+"' "$out" | sed 's/href="//;s/"$//' | grep -E "$pat" | head -12 >> "$LOG"
  f=$(grep -oE 'href="[^"]+"' "$out" | sed 's/href="//;s/"$//' | grep -E "$pat" | grep -E 'orig\.tar' | sort -V | tail -1)
  if [ -z "$f" ]; then
    # fallback: any matching file (e.g., non-debian-orig tarballs)
    f=$(grep -oE 'href="[^"]+"' "$out" | sed 's/href="//;s/"$//' | grep -E "$pat" | sort -V | tail -1)
  fi
  echo "pick[$o]: $f" >> "$LOG"
  [ -z "$f" ] && return 1
  for i in 1 2 3 4 5 6 7 8; do
    if curl -fL --connect-timeout 20 -m 1800 -o "$DST/$o.part" "https://deb.debian.org/debian/pool/main/$dir/$f" >> "$LOG" 2>&1; then
      if tar -tf "$DST/$o.part" >/dev/null 2>&1; then mv -f "$DST/$o.part" "$DST/$o"; echo "OK $o $(stat -c %s "$DST/$o") top=$(tar -tf "$DST/$o" | head -1)" >> "$LOG"; return 0; fi
    fi
    rm -f "$DST/$o.part"; echo "retry $o #$i" >> "$LOG"; sleep 4
  done
  return 1
}
dl c/cmake 'cmake_[0-9.]+\.orig\.tar\.(gz|xz)' cmake-src.tar.gz
dl l/llvm-toolchain-19 'llvm-toolchain-19_[0-9.]+\.orig\.tar\.(xz|gz)' llvm-src.tar.xz
echo "LLVM-DL-END" >> "$LOG"