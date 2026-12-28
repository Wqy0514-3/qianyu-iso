#!/bin/bash
# qianyu 阶段 5 批次 T3：桌面合成器与绘图栈
#   pcre2 -> glib -> fribidi -> cairo -> pango -> labwc(wlroots 0.18)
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
S5=/sources/s5
run() {
  name="$1"; shift
  if done_ "s5-$name"; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch8-s5-$name.log" 2>&1; then
    mark "s5-$name"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -30 "/tmp/ch8-s5-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/s5/$1"; mkdir -p "/build/s5/$1"; cd "/build/s5/$1" || exit 1; }
xcd()  { local d; d=$(find . -maxdepth 1 -mindepth 1 -type d | head -1); [ -n "$d" ] && cd "$d" || exit 1; }
mes() { meson setup build --prefix=/usr --buildtype=release "$@" && ninja -C build && ninja -C build install; }

step_pcre2() {
  prep pcre2; tar -xf "$S5/pcre2.tar.bz2"; xcd
  ./configure --prefix=/usr --disable-static --enable-jit --enable-pcre2-16 --enable-pcre2-32 \
    && make && make install
  pcre2-config --version
}
step_glib() {
  prep glib; tar -xf "$S5/glib.tar.xz"; xcd
  mes -Dtests=false -Dinstalled_tests=false -Dintrospection=disabled -Dman-pages=disabled \
      -Ddocumentation=false -Dnls=enabled -Dglib_debug=disabled -Dselinux=disabled \
      -Dxattr=true -Dlibmount=enabled -Dlibelf=enabled
  pkg-config --modversion glib-2.0
}
step_fribidi() {
  prep fribidi; tar -xf "$S5/fribidi.tar.xz"; xcd
  mes -Ddocs=false -Dtests=false -Dbin=false
  pkg-config --modversion fribidi
}
step_cairo() {
  prep cairo; tar -xf "$S5/cairo.tar.xz"; xcd
  mes -Dtests=disabled -Dspectre=disabled -Dgtk_doc=false -Dxlib=disabled -Dxcb=disabled \
      -Dglib=enabled -Dpng=enabled -Dzlib=enabled -Dfreetype=enabled -Dfontconfig=enabled \
      -Dsymbol-lookup=disabled -Dtee=disabled -Dlzo=disabled
  pkg-config --modversion cairo
}
step_harfbuzz12() {
  # pango 1.58 要求 harfbuzz >= 11；T1 装的 9.0.0 升级到 12.3.2
  prep harfbuzz; tar -xf "$S5/harfbuzz-new.tar.xz"; xcd
  mes -Dtests=disabled -Ddocs=disabled -Dintrospection=disabled -Dglib=enabled -Dfreetype=enabled -Dcairo=enabled
  pkg-config --modversion harfbuzz
}
step_meson13() {
  # fontconfig 2.17 / 新版 glib 生态要求 meson >= 1.6.1，升级系统里的 meson(纯 Python)
  prep meson; tar -xf "$S5/meson-new.tar.gz"; xcd
  pip3 install --no-index --no-build-isolation --no-deps . || pip3 install --no-index --no-build-isolation --no-deps --break-system-packages .
  meson --version
}
step_fontconfig17() {
  # pango 1.58 要求 fontconfig >= 2.17；T1 的 2.15.0 升到 2.17.1
  prep fontconfig; tar -xf "$S5/fontconfig-new.tar.xz"; xcd
  mes -Ddoc=disabled -Dtests=disabled -Dtools=disabled -Dnls=enabled
  pkg-config --modversion fontconfig | grep -q '^2\.17' || { echo "fontconfig 版本未升级: $(pkg-config --modversion fontconfig)"; exit 1; }
  fc-cache -f >/dev/null 2>&1 || true
}
step_pango() {
  prep pango; tar -xf "$S5/pango.tar.xz"; xcd
  mes -Dintrospection=disabled -Dbuild-testsuite=false -Dbuild-examples=false -Dman-pages=false \
      -Dxft=disabled -Dlibthai=disabled -Dfontconfig=enabled -Dcairo=enabled -Dfreetype=enabled
  pkg-config --modversion pango
}
step_libsfdo() {
  # labwc 0.8.3 依赖 libsfdo 的 basedir 组件
  prep libsfdo; tar -xf "$S5/libsfdo.tar.gz"; xcd
  mes -Dexamples=false -Dtests=false
  pkg-config --modversion libsfdo-basedir
}
step_labwc() {
  prep labwc; tar -xf "$S5/labwc.tar.gz"; xcd
  mes -Dman-pages=disabled -Dxwayland=disabled -Dsvg=disabled -Dicon=enabled -Dnls=enabled -Dtest=disabled
  ls -l /usr/bin/labwc
}

log "===== 阶段5 批次T3 开始 $(date) ====="
mkdir -p /build/s5
run pcre2 step_pcre2
run glib step_glib
run fribidi step_fribidi
run cairo step_cairo
run harfbuzz12 step_harfbuzz12
run meson13 step_meson13
run fontconfig17 step_fontconfig17
run pango step_pango
run libsfdo step_libsfdo
run labwc step_labwc
log "===== 阶段5 批次T3 全部完成 $(date) ====="