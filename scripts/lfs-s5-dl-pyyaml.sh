#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/p/pyyaml
for i in 1 2 3 4; do
  html=$(curl -sL --connect-timeout 15 -m 45 "$B/" 2>/dev/null)
  f=$(printf '%s\n' "$html" | grep -oE 'pyyaml_[0-9.]+\.orig\.tar\.gz' | sort -uV | tail -1)
  [ -n "$f" ] && break; sleep 2
done
echo "pick: $f"
[ -z "$f" ] && { echo NOLIST; exit 1; }
for i in 1 2 3 4; do
  if curl -fL --connect-timeout 20 -m 180 -o "$DST/pyyaml.tar.gz" "$B/$f" 2>/dev/null && tar -tf "$DST/pyyaml.tar.gz" >/dev/null 2>&1; then
    echo "OK $(stat -c %s "$DST/pyyaml.tar.gz")"; tar -tf "$DST/pyyaml.tar.gz" | head -2; exit 0
  fi
  rm -f "$DST/pyyaml.tar.gz"; sleep 2
done
echo FAIL