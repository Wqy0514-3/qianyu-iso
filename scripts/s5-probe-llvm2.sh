#!/bin/bash
fetch() { # dir -> echoes file listing html to stdout
  local d="$1" code
  for i in 1 2 3 4 5 6 7 8; do
    code=$(curl -sL --connect-timeout 15 -m 60 -w "%{http_code}" "https://deb.debian.org/debian/pool/main/$d/" 2>/dev/null)
    if [ "$code" = "200" ]; then return 0; fi
    sleep 3
  done
  return 1
}
for d in c/cmake l/llvm-toolchain-19; do
  echo "== $d"
  fetch "$d" > /tmp/pool_html_$$.txt
  grep -oE 'href="[^"]+"' /tmp/pool_html_$$.txt | sed 's/href="//;s/"$//' | grep -E 'orig\.tar' | sort -uV | tail -8
done