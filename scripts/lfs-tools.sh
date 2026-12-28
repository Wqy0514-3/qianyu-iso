#!/bin/bash
echo "== tools"
for t in curl wget python3 perl nc ncat openssl socat proxychains4 aria2c git; do
  printf "%-12s %s\n" "$t" "$(command -v "$t" || echo no)"
done
echo "== gateway: $(ip route | awk '/default/ {print $3; exit}')"
echo "== tarballs: $(ls -1 /root/qianyu-lfs/sources/*.tar.* 2>/dev/null | wc -l)"
echo "== kernel: $(ls -lh /root/qianyu-lfs/sources/linux-6.8* 2>/dev/null)"
echo "== total size: $(du -sh /root/qianyu-lfs/sources | cut -f1)"