#!/bin/bash
# qianyu 阶段 6 批次 B1：X11 基础库 + ALSA + SQLite + libepoxy + atk + at-spi2-core + gdk-pixbuf
# 目的：为 GTK3 与 Firefox 补齐运行库（全部从源码在 chroot 内构建）
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }
done_() { [ -f "/tmp/ch8-$1.done" ]; }
mark()  { touch "/tmp/ch8-$1.done"; }
S6=/sources/s6
run() {
  name="$1"; shift
  if done_ "s6-$name"; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch8-s6-$name.log" 2>&1; then
    mark "s6-$name"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -30 "/tmp/ch8-s6-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/s6/$1"; mkdir -p "/build/s6/$1"; cd "/build/s6/$1" || exit 1; }
xcd()  { local d; d=$(find . -maxdepth 1 -mindepth 1 -type d | head -1); [ -n "$d" ] && cd "$d" || exit 1; }
bauto() { # name tarball [configure flags...]
  name="$1"; tarf="$2"; shift 2
  prep "$name"; tar -xf "$S6/$tarf" || exit 1; xcd
  ./configure --prefix=/usr "$@" || exit 1
  make -j6 || exit 1
  make install || exit 1
}
bmeson() { # name tarball [meson args...]
  name="$1"; tarf="$2"; shift 2
  prep "$name"; tar -xf "$S6/$tarf" || exit 1; xcd
  meson setup build --prefix=/usr --libdir=lib --buildtype=release "$@" || exit 1
  ninja -C build -j6 || exit 1
  ninja -C build install || exit 1
}

mkdir -p /build/s6
[ -f /usr/share/aclocal/xorg-macros.m4 ] || cp "$S6/xorg-macros.m4" /usr/share/aclocal/

run xtrans    bauto xtrans    xtrans-1.6.0.tar.gz    --disable-static
run xorgproto bmeson xorgproto xorgproto-2025.1.tar.gz
run libxau    bauto libxau    libxau-1.0.11.tar.gz   --disable-static --docdir=/usr/share/doc/libXau-1.0.11
run libxdmcp  bauto libxdmcp  libxdmcp-1.1.5.tar.gz  --disable-static --docdir=/usr/share/doc/libXdmcp-1.1.5
run xcbproto  bauto xcbproto  xcb-proto-1.17.0.tar.gz
run libxcb    bauto libxcb    libxcb-1.17.0.tar.gz   --disable-static --disable-devel-docs --without-doxygen --enable-xinput --docdir=/usr/share/doc/libxcb-1.17.0
run libx11    bauto libx11    libx11-1.8.13.tar.gz   --disable-static --docdir=/usr/share/doc/libX11-1.8.13
run libxext   bauto libxext   libxext-1.3.4.tar.gz   --disable-static --docdir=/usr/share/doc/libXext-1.3.4
run libxrender bauto libxrender libxrender-0.9.13.tar.gz --disable-static --docdir=/usr/share/doc/libXrender-0.9.13
run libxfixes bauto libxfixes libxfixes-6.0.0.tar.gz --disable-static --docdir=/usr/share/doc/libXfixes-6.0.0
run libxi     bauto libxi     libxi-1.8.4.tar.xz     --disable-static --docdir=/usr/share/doc/libXi-1.8.4
run libxtst   bauto libxtst   libxtst-1.2.6.tar.gz   --disable-static --docdir=/usr/share/doc/libXtst-1.2.6
run libxrandr bauto libxrandr libxrandr-1.5.4.tar.gz --disable-static --docdir=/usr/share/doc/libXrandr-1.5.4
run libxcursor bauto libxcursor libxcursor-1.2.3.tar.gz --disable-static --docdir=/usr/share/doc/libXcursor-1.2.3
run libxcomposite bauto libxcomposite libxcomposite-0.4.6.tar.gz --disable-static --docdir=/usr/share/doc/libXcomposite-0.4.6
run libxdamage bauto libxdamage libxdamage-1.1.7.tar.xz --disable-static --docdir=/usr/share/doc/libXdamage-1.1.7
run libxinerama bauto libxinerama libxinerama-1.1.4.tar.gz --disable-static --docdir=/usr/share/doc/libXinerama-1.1.4
run alsa      bauto alsa      alsa-lib-1.2.16.1.tar.bz2 --disable-static --disable-maintainer-mode
run sqlite    bauto sqlite    sqlite-3.46.1.tar.xz  --disable-static --enable-fts5
run epoxy     bmeson epoxy    libepoxy-1.5.10.tar.gz -Ddocs=false -Dtests=false -Dx11=true -Dglx=yes -Degl=yes
run atk       bmeson atk      atk-2.36.0.tar.xz     -Ddocs=false -Dintrospection=false
run atspi     bmeson atspi    at-spi2-core-2.61.0.tar.xz -Ddocs=false -Dintrospection=disabled -Dx11=disabled -Dgtk2_atk_adaptor=false
run mime      bmeson mime     shared-mime-info-2.4.tar.bz2 -Dupdate-mimedb=true -Dbuild-translations=false -Dbuild-tests=false
run gdkpixbuf bmeson gdkpixbuf gdk-pixbuf-2.44.6.tar.xz -Dpng=enabled -Djpeg=disabled -Dtiff=disabled -Dgif=disabled -Dglycin=disabled -Dintrospection=disabled -Ddocumentation=false -Dman=false -Dtests=false -Dthumbnailer=disabled
run gdkpixbuf_cache bash -c 'G=/usr/lib/gdk-pixbuf-2.0/2.10.0; mkdir -p "$G"; /usr/bin/gdk-pixbuf-query-loaders > "$G/loaders.cache"; grep -c "gdk-pixbuf" "$G/loaders.cache" || true; ls /usr/lib/gdk-pixbuf-2.0/2.10.0/loaders | head'

log "B1 全部完成"
echo "== 关键库 =="
ls -l /usr/lib/libgtk* /usr/lib/libgdk* /usr/lib/libatk* /usr/lib/libepoxy* /usr/lib/libX11.so* /usr/lib/libxcb.so* 2>/dev/null | head -20
exit 0