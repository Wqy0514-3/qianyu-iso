#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/m/mtdev
for i in 1 2 3 4; do
  html=$(curl -sL --connect-timeout 15 -m 45 "$B/" 2>/dev/null)
  f=$(printf '%s\n' "$html" | grep -oE 'mtdev_[0-9.]+\.orig\.tar\.(gz|xz)\.?\w*|mtdev_[0-9.]+\.orig\.tar\.(gz|xz)' | sort -uV | tail -1)
  [ -n "$f" ] && break; sleep 2
done
echo "pick: $f"
[ -z "$f" ] && { echo NOLIST; exit 1; }
for i in 1 2 3 4; do
  if curl -fL --connect-timeout 20 -m 180 -o "$DST/mtdev.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/mtdev.tar.xz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/mtdev.tar.xz")"; tar -tf "$DST/mtdev.tar.xz" | head -2; exit 0
  fi
  rm -f "$DST/mtdev.tar.xz"; sleep 2
done
echo FAIL