#!/bin/bash
B=https://deb.debian.org/debian/pool/main/h/harfbuzz/
for i in 1 2 3 4 5 6; do
  rm -f /tmp/hbl.html
  out=$(curl -sL --connect-timeout 15 -m 50 -o /tmp/hbl.html -w "%{http_code} %{size_download}" "$B" 2>&1)
  echo "try$i rc=$? [$out] file=$([ -f /tmp/hbl.html ] && stat -c %s /tmp/hbl.html || echo none)"
  if [ -s /tmp/hbl.html ]; then break; fi
  sleep 3
done
grep -oE 'harfbuzz_[0-9.]+\.orig\.tar\.xz' /tmp/hbl.html 2>/dev/null | sort -uV | tail -3