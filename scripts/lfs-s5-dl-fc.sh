#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/f/fontconfig/
for i in 1 2 3 4 5 6 7 8; do
  rm -f /tmp/fcl.html
  out=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/fcl.html -w "%{http_code} %{size_download}" "$B" 2>&1)
  echo "try$i [$out]"
  [ -s /tmp/fcl.html ] && break
  sleep 3
done
f=$(grep -oE 'fontconfig_[0-9.]+\.orig\.tar\.(xz|gz)' /tmp/fcl.html | sort -uV | tail -1)
echo "pick: $f"
[ -z "$f" ] && exit 1
for i in 1 2 3 4 5 6 7 8; do
  if curl -fL --connect-timeout 20 -m 600 -o "$DST/fontconfig-new.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/fontconfig-new.tar.xz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/fontconfig-new.tar.xz") top=$(tar -tf "$DST/fontconfig-new.tar.xz" | head -1)"; exit 0
  fi
  rm -f "$DST/fontconfig-new.tar.xz"; sleep 3
done
echo FAIL