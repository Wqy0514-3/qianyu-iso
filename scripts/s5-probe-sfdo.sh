#!/bin/bash
for d in libs/libsfdo l/libsfdo; do
  echo "== $d"
  for i in 1 2 3 4 5 6; do
    rm -f /tmp/sf.html
    out=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/sf.html -w "%{http_code} %{size_download}" "https://deb.debian.org/debian/pool/main/$d/" 2>&1)
    echo "try$i [$out]"
    [ -s /tmp/sf.html ] && break; sleep 3
  done
  grep -oE 'href="[^"]+"' /tmp/sf.html 2>/dev/null | sed 's/href="//;s/"$//' | grep -vE '^\?' | head -12
done