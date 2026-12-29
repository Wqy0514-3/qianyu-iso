#!/bin/bash
B=https://mirrors.tuna.tsinghua.edu.cn/debian
for spec in "pool/main/f/firefox-esr" "pool/main/n/nss" "pool/main/n/nspr"; do
  echo "== $spec =="
  curl -sL -m 25 "$B/$spec/" | grep -oE 'href="[^"]+"' | sed 's/href="//;s/"//' | grep -E '\.(deb|orig\.tar\.(xz|gz|bz2))$' | grep -vE 'dbg|dbgsym|dev\.deb|_lib|lsb|autoconf|doc' | sort -uV | tail -8
done