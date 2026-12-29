#!/bin/bash
for d in f/fonts-noto-cjk f/fonts-noto-color-emoji; do
  echo "== $d"
  for i in 1 2 3; do
    code=$(curl -sL --connect-timeout 15 -m 60 -o /tmp/pool.html -w "%{http_code} %{size_download}" "https://deb.debian.org/debian/pool/main/$d/")
    echo "try$i: [$code]"
    case "$code" in 200*) break;; esac
    sleep 3
  done
  grep -oE 'href="[^"]+\.deb"' /tmp/pool.html | tail -8
done