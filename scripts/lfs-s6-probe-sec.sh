#!/bin/bash
for base in https://mirrors.tuna.tsinghua.edu.cn/debian-security/pool/updates/main/f/firefox-esr/ https://mirrors.tuna.tsinghua.edu.cn/debian-security/pool/updates/main/n/nss/ https://mirrors.ustc.edu.cn/debian-security/pool/updates/main/f/firefox-esr/; do
  echo "== $base =="
  curl -sL -m 25 "$base" | grep -oE 'firefox-esr_[0-9][^"]*_amd64\.deb' | sort -uV | tail -6
done
echo "== libvpx / libevent sources =="
for spec in pool/main/libv/libvpx pool/main/libe/libevent; do
  echo "-- $spec --"
  curl -sL -m 25 "https://mirrors.tuna.tsinghua.edu.cn/debian/$spec/" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//;s/"//' | sort -uV | tail -4
done