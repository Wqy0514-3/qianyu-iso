#!/bin/bash
for d in c/cmake l/llvm-toolchain-19 l/llvm-toolchain-20 l/llvm-toolchain-18; do
  echo "== $d"
  for i in 1 2 3 4 5 6; do
    rm -f /tmp/pl.html
    code=$(curl -sL --connect-timeout 15 -m 60 -o /tmp/pl.html -w "%{http_code} %{size_download}" "https://deb.debian.org/debian/pool/main/$d/" 2>/dev/null)
    if [ "$code" = "200 0" ]; then :; fi
    sz=$(stat -c %s /tmp/pl.html 2>/dev/null || echo 0)
    echo " try$i: $code"
    [ "$sz" -gt 500 ] && break
    sleep 3
  done
  grep -oE 'href="[^"]+"' /tmp/pl.html 2>/dev/null | sed 's/href="//;s/"$//' | grep -vE '^\?|\.deb"|\.dsc"|debian\.tar' | head -10
done