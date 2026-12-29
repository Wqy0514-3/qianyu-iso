#!/bin/bash
# 阶段 6 下载：GTK3 / X11 / NSS / NSPR / Firefox ESR 源码与二进制
set -u
D=/root/qianyu-lfs/sources/s6
mkdir -p "$D"
B=https://mirrors.tuna.tsinghua.edu.cn/debian
get() { # 输出文件名 URL
  out="$D/$1"; url="$2"
  if [ -s "$out" ] && [ "$(stat -c %s "$out")" -gt 1000 ]; then echo "SKIP $1"; return 0; fi
  for i in 1 2 3 4; do
    if curl -fL --connect-timeout 15 -m 280 -o "$out" "$url" 2>/dev/null && [ "$(stat -c %s "$out")" -gt 1000 ]; then echo "OK   $1 $(stat -c %s "$out")"; return 0; fi
    rm -f "$out"; sleep 2
  done
  echo "FAIL $1 $url"; return 1
}
pget() { get "$1" "$B/$2"; }

pget libepoxy-1.5.10.tar.gz        pool/main/libe/libepoxy/libepoxy_1.5.10.orig.tar.gz
pget atk-2.36.0.tar.xz              pool/main/a/atk1.0/atk1.0_2.36.0.orig.tar.xz
pget at-spi2-core-2.61.0.tar.xz     pool/main/a/at-spi2-core/at-spi2-core_2.61.0.orig.tar.xz
pget gdk-pixbuf-2.44.6.tar.xz       "pool/main/g/gdk-pixbuf/gdk-pixbuf_2.44.6%2Bdfsg.orig.tar.xz"
pget xorgproto-2025.1.tar.gz        pool/main/x/xorgproto/xorgproto_2025.1.orig.tar.gz
pget libxau-1.0.11.tar.gz           pool/main/libx/libxau/libxau_1.0.11.orig.tar.gz
pget libxdmcp-1.1.5.tar.gz          pool/main/libx/libxdmcp/libxdmcp_1.1.5.orig.tar.gz
pget xcb-proto-1.17.0.tar.gz        pool/main/x/xcb-proto/xcb-proto_1.17.0.orig.tar.gz
pget libxcb-1.17.0.tar.gz           pool/main/libx/libxcb/libxcb_1.17.0.orig.tar.gz
pget libx11-1.8.13.tar.gz           pool/main/libx/libx11/libx11_1.8.13.orig.tar.gz
pget libxext-1.3.4.tar.gz           pool/main/libx/libxext/libxext_1.3.4.orig.tar.gz
pget libxrender-0.9.13.tar.gz       pool/main/libx/libxrender/libxrender_0.9.13.orig.tar.gz
pget libxi-1.8.4.tar.xz             pool/main/libx/libxi/libxi_1.8.4.orig.tar.xz
pget libxrandr-1.5.4.tar.gz         pool/main/libx/libxrandr/libxrandr_1.5.4.orig.tar.gz
pget libxcursor-1.2.3.tar.gz        pool/main/libx/libxcursor/libxcursor_1.2.3.orig.tar.gz
pget libxfixes-6.0.0.tar.gz         pool/main/libx/libxfixes/libxfixes_6.0.0.orig.tar.gz
pget libxcomposite-0.4.6.tar.gz     pool/main/libx/libxcomposite/libxcomposite_0.4.6.orig.tar.gz
pget libxdamage-1.1.7.tar.xz        pool/main/libx/libxdamage/libxdamage_1.1.7.orig.tar.xz
pget libxtst-1.2.6.tar.gz           pool/main/libx/libxtst/libxtst_1.2.6.orig.tar.gz
pget libxinerama-1.1.4.tar.gz       pool/main/libx/libxinerama/libxinerama_1.1.4.orig.tar.gz
pget alsa-lib-1.2.16.1.tar.bz2      pool/main/a/alsa-lib/alsa-lib_1.2.16.1.orig.tar.bz2
pget sqlite-3.46.1.tar.xz           pool/main/s/sqlite3/sqlite3_3.46.1.orig.tar.xz
pget gtk-3.24.49.tar.xz             "pool/main/g/gtk%2B3.0/gtk%2B3.0_3.24.49.orig.tar.xz"
get xutils-dev.deb                  "$B/pool/main/x/xutils-dev/xutils-dev_7.7+7_amd64.deb"
get nss-3.135.tar.gz                https://ftp.mozilla.org/pub/security/nss/releases/NSS_3_135_RTM/src/nss-3.135.tar.gz
get nspr-4.41.tar.gz                https://ftp.mozilla.org/pub/nspr/releases/v4.41/src/nspr-4.41.tar.gz
get firefox-140.6.0esr.tar.xz       https://ftp.mozilla.org/pub/firefox/releases/140.6.0esr/linux-x86_64/en-US/firefox-140.6.0esr.tar.xz
echo "== tar 校验 =="
for f in "$D"/*.tar.*; do tar -tf "$f" >/dev/null 2>&1 && echo "good $(basename "$f")" || echo "BAD  $(basename "$f")"; done
echo "== xutils-dev 提取 xorg-macros =="
rm -rf /tmp/xutils && mkdir -p /tmp/xutils && dpkg-deb -x "$D/xutils-dev.deb" /tmp/xutils && find /tmp/xutils -name 'xorg-macros.m4' -ls