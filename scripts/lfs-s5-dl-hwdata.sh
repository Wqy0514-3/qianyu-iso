#!/bin/bash
# 取 hwdata 的 pnp.ids 给 libdisplay-info 构建用（并装到系统 /usr/share/hwdata/）
L=/root/qianyu-lfs/lfs
DST=/root/qianyu-lfs/sources/s5
B=https://deb.debian.org/debian/pool/main/h/hwdata
for i in 1 2 3 4; do
  html=$(curl -sL --connect-timeout 15 -m 45 "$B/" 2>/dev/null)
  f=$(printf '%s\n' "$html" | grep -oE 'hwdata_[0-9.]+\.orig\.tar\.(gz|xz)' | sort -uV | tail -1)
  [ -n "$f" ] && break; sleep 2
done
echo "pick: $f"
[ -z "$f" ] && { echo NOLIST; exit 1; }
for i in 1 2 3 4; do
  if curl -fL --connect-timeout 20 -m 240 -o "$DST/hwdata.tar.xz" "$B/$f" 2>/dev/null && tar -tf "$DST/hwdata.tar.xz" >/dev/null 2>&1; then break; fi
  rm -f "$DST/hwdata.tar.xz"; sleep 2
done
tar -tf "$DST/hwdata.tar.xz" | grep -E 'pnp\.ids$|^[^/]+/$' | head -5
mkdir -p "$L/usr/share/hwdata"
tar -xf "$DST/hwdata.tar.xz" --strip-components=1 -C "$L/usr/share/hwdata" --wildcards '*/pnp.ids'
ls -l "$L/usr/share/hwdata/pnp.ids"