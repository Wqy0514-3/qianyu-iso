#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/h/harfbuzz
for i in 1 2 3 4 5; do
  code=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/hbl.html -w "%{http_code}" "$B/")
  [ "${code:0:1}" = 2 ] && break; sleep 3
done
f=$(grep -oE 'harfbuzz_[0-9.]+\.orig\.tar\.xz' /tmp/hbl.html | sort -uV | tail -1)
echo "pick: $f"
[ -z "$f" ] && exit 1
for i in 1 2 3 4 5; do
  if curl -fL --connect-timeout 20 -m 600 -o "$DST/harfbuzz-new.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/harfbuzz-new.tar.xz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/harfbuzz-new.tar.xz") top=$(tar -tf "$DST/harfbuzz-new.tar.xz" | head -1)"; exit 0
  fi
  rm -f "$DST/harfbuzz-new.tar.xz"; sleep 2
done
echo FAIL