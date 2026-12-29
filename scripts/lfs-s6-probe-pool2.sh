#!/bin/bash
pool_dir() {
  src="$1"; d="$2"
  html=$(curl -sL --connect-timeout 8 -m 18 "https://deb.debian.org/debian/$d/" 2>/dev/null)
  files=$(printf '%s\n' "$html" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//;s/"//' | sort -uV | tail -3 | tr '\n' ' ')
  printf '%-16s %s\n' "$src" "${files:-<none>}"
}
pool_dir libepoxy pool/main/libe/libepoxy
pool_dir util-macros pool/main/u/util-macros
pool_dir libxcb pool/main/libx/libxcb
pool_dir libxext pool/main/libx/libxext
pool_dir libxrender pool/main/libx/libxrender
pool_dir libxi pool/main/libx/libxi
pool_dir libxrandr pool/main/libx/libxrandr
pool_dir libxcursor pool/main/libx/libxcursor
pool_dir libxfixes pool/main/libx/libxfixes
pool_dir libxcomposite pool/main/libx/libxcomposite
pool_dir libxdamage pool/main/libx/libxdamage
pool_dir libxtst pool/main/libx/libxtst
pool_dir libxinerama pool/main/libx/libxinerama
pool_dir alsa-lib pool/main/a/alsa-lib
pool_dir sqlite3 pool/main/s/sqlite3
pool_dir gtk+3.0 "pool/main/g/gtk%2B3.0"
pool_dir gtk3 pool/main/g/gtk3