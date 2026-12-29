#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "== build tools =="
for c in gcc g++ make bison flex pkg-config gettext msgfmt xgettext perl python3 git; do
  printf "%-12s %s\n" "$c" "$([ -x $L/usr/bin/$c ] && echo yes || echo no)"
done
echo "== wine source download test =="
cd /root/qianyu-lfs/sources/s6/wine
if curl -fsSL -I --max-time 20 https://dl.winehq.org/wine/source/9.0/wine-9.0.tar.xz 2>&1 | head -3; then echo winehq-ok; fi
echo "== mingw packages in bookworm =="
for p in gcc-mingw-w64-x86-64-posix gcc-mingw-w64-i686-posix binutils-mingw-w64-x86-64 binutils-mingw-w64-i686 mingw-w64-x86-64-dev mingw-w64-i686-dev mingw-w64-common gcc-mingw-w64-x86-64 gcc-mingw-w64-i686 gcc-mingw-w64-base; do
  gzip -dc amd64.gz | awk -v pkg="$p" 'BEGIN{RS="\n\n"} $0 ~ "^Package: "pkg"\n" {print "---"; print}' | grep -E '^(Package|Version|Installed-Size|Depends):' | head -5
done