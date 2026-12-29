#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian
get() {
  out="$D/$1"; url="$2"
  rm -f "$out"
  for i in 1 2 3; do
    if curl -fL --connect-timeout 15 -m 290 -o "$out" "$url" 2>/dev/null && [ "$(stat -c %s "$out")" -gt 1000 ]; then echo "OK $1 $(stat -c %s "$out")"; return 0; fi
    rm -f "$out"; sleep 2
  done
  echo "FAIL $1"; return 1
}
get firefox-esr_153.9.0esr-1_amd64.deb "$B/pool/main/f/firefox-esr/firefox-esr_153.9.0esr-1_amd64.deb"
get nss-3.134.tar.gz "$B/pool/main/n/nss/nss_3.134.orig.tar.gz"
get nspr-4.41.tar.gz "$B/pool/main/n/nspr/nspr_4.41.orig.tar.gz"
rm -f "$D/nss-3.135.tar.gz" "$D/nspr-4.41.tar.gz"
echo "== firefox-esr deb 依赖 =="
dpkg-deb -f "$D/firefox-esr_153.9.0esr-1_amd64.deb" Depends Package Version 2>/dev/null
dpkg-deb -c "$D/firefox-esr_153.9.0esr-1_amd64.deb" 2>/dev/null | head -12