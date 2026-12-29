#!/bin/bash
B=https://deb.debian.org/debian/pool/main
for p in \
 "libe/libevdev/libevdev_1.13.2+dfsg.orig.tar.xz" \
 "libe/libevdev/libevdev_1.13.2.orig.tar.xz" \
 "libe/libevdev/libevdev_1.13.1+dfsg.orig.tar.xz" \
 "libe/libevdev/libevdev_1.13.1.orig.tar.xz" \
 "w/wlroots/wlroots_0.18.1.orig.tar.xz" \
 "w/wlroots/wlroots_0.18.1.orig.tar.gz" \
 "w/wlroots/wlroots_0.18.0.orig.tar.xz" \
 "w/wlroots/wlroots_0.18.0.orig.tar.gz" \
 "w/wlroots/wlroots_0.17.1.orig.tar.gz" \
 "w/wlroots/wlroots_0.19.0.orig.tar.gz" ; do
  code=$(curl -sIL --connect-timeout 15 -m 30 -o /dev/null -w '%{http_code}' "$B/$p")
  echo "$code $p"
done
echo "== listings =="
for d in libe/libevdev w/wlroots w/wlroots0.18 s/seatd; do
  n=$(curl -sL --connect-timeout 15 -m 40 "$B/$d/" | grep -oE 'orig\.tar\.(xz|gz|bz2)' | wc -l)
  echo "$d -> $n orig files"
done