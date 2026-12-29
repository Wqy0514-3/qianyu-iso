#!/bin/bash
# qianyu 阶段 6 批次 B3：为 cairo 启用 Xlib/XCB 后端并重编 GTK3（同时启用 X11+Wayland 后端），修复 Firefox 需要的 gdk_x11_* 符号
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }
S6=/sources/s6
SRC=/sources/s5
run() {
  name="$1"; shift
  if [ -f "/tmp/ch8-s6-$name.done" ]; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch8-s6-$name.log" 2>&1; then
    touch "/tmp/ch8-s6-$name.done"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -40 "/tmp/ch8-s6-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/s6/$1"; mkdir -p "/build/s6/$1"; cd "/build/s6/$1" || exit 1; }

step_cairo() {
  prep cairo; tar -xf "$SRC/cairo.tar.xz" || exit 1
  cd cairo-* || exit 1
  meson setup build --prefix=/usr --libdir=lib --buildtype=release \
    -Dtests=disabled -Dspectre=disabled -Dgtk_doc=false \
    -Dxlib=enabled -Dxcb=enabled -Dglib=enabled -Dpng=enabled -Dzlib=enabled \
    -Dfreetype=enabled -Dfontconfig=enabled -Dsymbol-lookup=disabled -Dtee=disabled -Dlzo=disabled || exit 1
  ninja -C build -j6 || exit 1
  ninja -C build install || exit 1
  ldconfig 2>/dev/null || true
  ls /usr/lib/pkgconfig/cairo-xlib.pc /usr/lib/pkgconfig/cairo-xcb.pc
  pkg-config --modversion cairo
}

step_gtk2() {
  prep gtk2; tar -xf "$S6/gtk-3.24.49.tar.xz" || exit 1; cd gtk-3.24.49 || exit 1
  meson setup build --prefix=/usr --libdir=lib --buildtype=release \
    -Dx11_backend=true -Dwayland_backend=true -Dbroadway_backend=false \
    -Dxinerama=no -Dcloudproviders=false -Dprofiler=false -Dtracker3=false \
    -Dcolord=no -Dgtk_doc=false -Dman=false -Dintrospection=false \
    -Ddemos=false -Dexamples=false -Dtests=false -Dinstalled_tests=false \
    -Dprint_backends=file || exit 1
  ninja -C build -j6 || exit 1
  ninja -C build install || exit 1
  ldconfig 2>/dev/null || true
  echo "== symbols =="
  nm -D /usr/lib/libgdk-3.so.0 | grep -c "gdk_x11_display_get_xdisplay"
  nm -D /usr/lib/libgdk-3.so.0 | grep -c "gdk_wayland_display_get_type"
  ls -l /usr/lib/libgtk-3.so.0* /usr/lib/libgdk-3.so.0* | head -4
}

run cairo-x11 step_cairo
run gtk-x11   step_gtk2
log "B3 全部完成"