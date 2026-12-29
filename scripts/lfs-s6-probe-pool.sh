#!/bin/bash
# 探测 Debian pool 中 GTK3/Firefox 依赖源码包可用版本（只列出候选文件名）
pool_dir() {
  src="$1"
  case "$src" in
    lib*) d="pool/main/${src:0:4}/$src" ;;
    *)    d="pool/main/${src:0:1}/$src" ;;
  esac
  html=$(curl -sL --connect-timeout 12 -m 30 "https://deb.debian.org/debian/$d/" 2>/dev/null)
  if [ -z "$html" ]; then d2="pool/main/${src:0:1}/$src"; html=$(curl -sL --connect-timeout 12 -m 30 "https://deb.debian.org/debian/$d2/" 2>/dev/null); fi
  files=$(printf '%s\n' "$html" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//;s/"//' | sort -uV | tail -3 | tr '\n' ' ')
  printf '%-18s %s\n' "$src" "${files:-<none>}"
}
for p in libepoxy atk1.0 at-spi2-core gdk-pixbuf xorgproto util-macros libxau libxdmcp xcb-proto libxcb libx11 libxext libxrender libxi libxrandr libxcursor libxfixes libxcomposite libxdamage libxtst libxinerama alsa-lib sqlite3 gtk+3.0 libxkbcommon; do pool_dir "$p"; done