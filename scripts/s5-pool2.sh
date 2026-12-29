#!/bin/bash
for d in l/labwc; do
  echo "== $d"
  for i in 1 2 3 4 5; do
    code=$(curl -sL --connect-timeout 15 -m 60 -o /tmp/pool2.html -w "%{http_code} %{size_download}" "https://deb.debian.org/debian/pool/main/$d/")
    echo "try$i: [$code]"
    case "$code" in 200*) break;; esac
    sleep 3
  done
  grep -oE 'href="[^"]+"' /tmp/pool2.html | sed 's/href="//;s/"$//' | grep -vE '^\?|\?C=' | head -30
done