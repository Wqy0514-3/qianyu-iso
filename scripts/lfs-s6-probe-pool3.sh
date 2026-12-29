#!/bin/bash
# 探测清华 Debian 镜像 pool 中 GTK3/Firefox 依赖源码包候选
B=https://mirrors.tuna.tsinghua.edu.cn/debian
pool_dir() {
  src="$1"; d="$2"
  html=$(curl -sL --connect-timeout 10 -m 25 "$B/$d/" 2>/dev/null)
  files=$(printf '%s\n' "$html" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//;s/"//' | sort -uV | tail -2 | tr '\n' ' ')
  printf '%-16s %s\n' "$src" "${files:-<none>}"
}
pool_dir libepoxy pool/main/libe/libepoxy
pool_dir util-macros pool/main/u/util-macros
pool_dir libxcb pool/main/libx/libxcb
pool_dir libxext pool/main/libx/libxext
pool_dir libxi pool/main/libx/libxi
pool_dir libxcomposite pool/main/libx/libxcomposite
pool_dir libxinerama pool/main/libx/libxinerama
pool_dir alsa-lib pool/main/a/alsa-lib
pool_dir gtk+3.0 pool/main/g/gtk%2B3.0
pool_dir atk1.0 pool/main/a/atk1.0
pool_dir at-spi2-core pool/main/a/at-spi2-core
pool_dir gdk-pixbuf pool/main/g/gdk-pixbuf
pool_dir xorgproto pool/main/x/xorgproto
pool_dir libxau pool/main/libx/libxau
pool_dir libxdmcp pool/main/libx/libxdmcp
pool_dir xcb-proto pool/main/x/xcb-proto
pool_dir libx11 pool/main/libx/libx11
pool_dir libxrender pool/main/libx/libxrender
pool_dir libxrandr pool/main/libx/libxrandr
pool_dir libxcursor pool/main/libx/libxcursor
pool_dir libxfixes pool/main/libx/libxfixes
pool_dir libxdamage pool/main/libx/libxdamage
pool_dir libxtst pool/main/libx/libxtst
pool_dir sqlite3 pool/main/s/sqlite3