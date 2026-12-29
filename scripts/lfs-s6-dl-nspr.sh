#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian
rm -f "$D/firefox-esr_153.9.0esr-1_amd64.deb" "$D/nss-3.135.tar.gz" "$D/nspr-4.41.tar.gz"
curl -fL -m 120 -o "$D/nspr-4.41.tar.gz" "$B/pool/main/n/nspr/nspr_4.41.orig.tar.gz" && echo "nspr $(stat -c %s "$D/nspr-4.41.tar.gz")"
tar -tf "$D/nspr-4.41.tar.gz" >/dev/null && echo nspr-good
ls "$D" | wc -l; du -sh "$D"