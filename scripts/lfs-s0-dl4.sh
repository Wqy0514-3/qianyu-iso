#!/bin/bash
# 补齐 2 个失败包：expat、libxcrypt（多镜像回退）
cd /root/qianyu-lfs/sources || exit 1
LOG=/root/qianyu-lfs/logs/s0-dl4.log
: > "$LOG"
get() {
  name="$1"; shift
  if [ -s "$name" ] && tar -tf "$name" >/dev/null 2>&1; then echo "HAVE $name" >> "$LOG"; return 0; fi
  rm -f "$name"
  for u in "$@"; do
    echo "try $name <- $u" >> "$LOG"
    if wget -q --tries=2 --timeout=25 -O "$name.part" "$u" && tar -tf "$name.part" >/dev/null 2>&1; then
      mv "$name.part" "$name"
      echo "OK $name $(stat -c%s "$name") <- $u" >> "$LOG"
      return 0
    fi
    rm -f "$name.part"
  done
  echo "FAIL $name" >> "$LOG"
  return 1
}
get expat-2.6.2.tar.xz \
  "https://github.com/libexpat/libexpat/releases/download/R_2_6_2/expat-2.6.2.tar.xz" \
  "https://deb.debian.org/debian/pool/main/e/expat/expat_2.6.2.orig.tar.xz" \
  "https://prdownloads.sourceforge.net/expat/expat-2.6.2.tar.xz"
get libxcrypt-4.4.36.tar.xz \
  "https://deb.debian.org/debian/pool/main/libx/libxcrypt/libxcrypt_4.4.36.orig.tar.xz" \
  "https://github.com/besser82/libxcrypt/releases/download/v4.4.36/libxcrypt-4.4.36.tar.xz"
echo "== summary" >> "$LOG"
cat "$LOG"