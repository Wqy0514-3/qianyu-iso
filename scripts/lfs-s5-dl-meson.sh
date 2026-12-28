#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/m/meson/
for i in 1 2 3 4 5 6 7 8; do
  rm -f /tmp/msl.html
  out=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/msl.html -w "%{http_code} %{size_download}" "$B" 2>&1)
  echo "try$i [$out]"
  [ -s /tmp/msl.html ] && break
  sleep 3
done
grep -oE 'href="[^"]+"' /tmp/msl.html | sed 's/href="//;s/"$//' | head -20
f=$(grep -oE 'meson_[0-9.]+\.orig\.tar\.(gz|xz)' /tmp/msl.html | sort -uV | tail -1)
echo "pick: $f"
[ -z "$f" ] && exit 1
for i in 1 2 3 4 5 6 7 8; do
  if curl -fL --connect-timeout 20 -m 600 -o "$DST/meson-new.tar.gz" "$B/$f" 2>/dev/null && tar -tf "$DST/meson-new.tar.gz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/meson-new.tar.gz") top=$(tar -tf "$DST/meson-new.tar.gz" | head -1)"; exit 0
  fi
  rm -f "$DST/meson-new.tar.gz"; sleep 3
done
echo FAIL