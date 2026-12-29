#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
for d in pool/main/w/waydroid/ pool/main/g/gbinder-python/ pool/main/libl/libgbinder/ pool/main/libg/libglibutil/ pool/main/a/android-platform-tools/; do
  echo "== $d"
  curl -s --max-time 30 "$M/$d" | grep -oE 'href="[^"]+\.deb"' | sed 's/href="//;s/"//' | grep -E 'amd64|_all' | sort -u | head -12
done
echo "== backports waydroid =="
curl -s --max-time 30 "$M/dists/bookworm-backports/main/binary-amd64/Packages.gz" | zcat 2>/dev/null | grep -A3 -E '^Package: (waydroid|python3-gbinder|lxc)$' | head -30