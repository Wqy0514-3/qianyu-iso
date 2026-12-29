#!/bin/bash
for i in 1 2 3; do
  code=$(curl -sL --connect-timeout 15 -m 40 -o /tmp/wpl.html -w "%{http_code} %{size_download}" "https://deb.debian.org/debian/pool/main/w/wayland-protocols/")
  echo "try$i: [$code]"
  [ -f /tmp/wpl.html ] && grep -c href /tmp/wpl.html
  case "$code" in 200*) break;; esac
  sleep 3
done
grep -oE 'wayland-protocols_[0-9.]+\.orig\.tar\.xz' /tmp/wpl.html | sort -uV | tail -3
echo ---
head -c 300 /tmp/wpl.html