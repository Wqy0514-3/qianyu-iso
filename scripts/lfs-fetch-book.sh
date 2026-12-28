#!/bin/bash
mkdir -p /root/qianyu-lfs/docs && cd /root/qianyu-lfs/docs || exit 1
for n in LFS-BOOK-12.2-systemd-NOCHUNKS.html LFS-BOOK-12.2-NOCHUNKS.html; do
  curl -sL --max-time 90 -o "$n" -w "$n: %{http_code} %{size_download}\n" "https://www.linuxfromscratch.org/lfs/downloads/12.2/$n"
  head -c 200 "$n" | tr -d '\n'; echo
done
ls -la