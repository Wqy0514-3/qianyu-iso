#!/bin/bash
D=/root/qianyu-lfs/sources/s6
B=https://mirrors.tuna.tsinghua.edu.cn/debian-security/pool/updates/main/f/firefox-esr
curl -fL -m 280 -o "$D/firefox-esr_bw.deb" "$B/firefox-esr_153.9.0esr-1~deb12u1_amd64.deb" 2>/dev/null && echo "deb $(stat -c %s "$D/firefox-esr_bw.deb")"
echo "== Depends =="
dpkg-deb -f "$D/firefox-esr_bw.deb" Depends Version
X=/tmp/ffbw; rm -rf "$X"; mkdir -p "$X"; dpkg-deb -x "$D/firefox-esr_bw.deb" "$X"
L=$(ls "$X/usr/lib" | head -1); P="$X/usr/lib/$L"
echo "dir=$P"
for f in "$P/libxul.so" "$P/libmozgtk.so" "$P/firefox-bin"; do
  [ -f "$f" ] || continue
  echo "$(basename "$f") GLIBC: $(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -3 | tr '\n' ' ')"
done
echo "== NEEDED libxul (non-lib*.so inside) =="
objdump -p "$P/libxul.so" 2>/dev/null | grep NEEDED | sed 's/.*NEEDED *//' | grep -vE '^lib(moz|gk|lgpl)' | tr '\n' ' '; echo