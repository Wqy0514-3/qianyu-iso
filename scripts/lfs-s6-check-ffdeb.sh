#!/bin/bash
D=/root/qianyu-lfs/sources/s6
X=/tmp/ffdeb
rm -rf "$X"; mkdir -p "$X"
dpkg-deb -x "$D/firefox-esr_153.9.0esr-1_amd64.deb" "$X"
ls "$X/usr/lib/firefox-esr" | head -20
echo "== max GLIBC symbol =="
for f in "$X/usr/lib/firefox-esr/firefox" "$X/usr/lib/firefox-esr/libxul.so" "$X/usr/lib/firefox-esr/libmozgtk.so" "$X/usr/lib/firefox-esr/libnss3.so" "$X/usr/lib/firefox-esr/libnspr4.so"; do
  [ -f "$f" ] || continue
  v=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -3 | tr '\n' ' ')
  echo "$(basename "$f"): $v"
done
echo "== NEEDED of libxul =="
objdump -p "$X/usr/lib/firefox-esr/libxul.so" 2>/dev/null | grep NEEDED | sed 's/.*NEEDED *//' | tr '\n' ' '; echo
echo "== NEEDED of firefox =="
objdump -p "$X/usr/lib/firefox-esr/firefox" 2>/dev/null | grep NEEDED | sed 's/.*NEEDED *//' | tr '\n' ' '; echo
ls "$X/usr/lib/firefox-esr" | grep -E '^lib' | tr '\n' ' '