#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/h/harfbuzz
f=harfbuzz_12.3.2.orig.tar.xz
for i in 1 2 3 4 5 6 7 8; do
  if curl -fL --connect-timeout 20 -m 600 -o "$DST/harfbuzz-new.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/harfbuzz-new.tar.xz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/harfbuzz-new.tar.xz") top=$(tar -tf "$DST/harfbuzz-new.tar.xz" | head -1)"; exit 0
  fi
  rm -f "$DST/harfbuzz-new.tar.xz"; sleep 3
done
echo FAIL