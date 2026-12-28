#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/libs/libsfdo/
for i in 1 2 3 4 5 6; do
  rm -f /tmp/sf.html
  out=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/sf.html -w "%{http_code} %{size_download}" "$B" 2>&1)
  [ -s /tmp/sf.html ] && break; sleep 3
done
grep -oE 'href="[^"]+"' /tmp/sf.html | sed 's/href="//;s/"$//' | grep -E 'orig|debian\.tar' | head
f=$(grep -oE 'libsfdo_[0-9.]+\.orig\.tar\.(xz|gz)' /tmp/sf.html | sort -uV | tail -1)
echo "pick: $f"
[ -z "$f" ] && exit 1
for i in 1 2 3 4 5 6; do
  if curl -fL --connect-timeout 20 -m 300 -o "$DST/libsfdo.tar.gz" "$B/$f" 2>/dev/null && tar -tf "$DST/libsfdo.tar.gz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/libsfdo.tar.gz") top=$(tar -tf "$DST/libsfdo.tar.gz" | head -1)"; tar -tf "$DST/libsfdo.tar.gz" | grep -E 'meson|CMake|Makefile' | head -5; exit 0
  fi
  rm -f "$DST/libsfdo.tar.gz"; sleep 3
done
echo FAIL