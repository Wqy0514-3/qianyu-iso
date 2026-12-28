#!/bin/bash
# qianyu 阶段 5 批次 T1：图形/字体/输入/Wayland 基础库（chroot 内执行）
# libpng -> freetype -> harfbuzz -> fontconfig -> pixman -> libdrm -> libxml2
# -> libxkbcommon -> xkeyboard-config -> libevdev -> libdisplay-info -> wayland
# -> wayland-protocols -> seatd -> libinput   （wlroots 需等 mesa 就绪，放 T2）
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

step_libpng() {
  prep libpng; tar -xf "$S5/libpng-1.6.44.tar.xz"; xcd
  ./configure --prefix=/usr --disable-static && make && make install
}
step_freetype() {
  prep freetype; tar -xf "$S5/freetype-2.13.3.tar.xz"; xcd
  ./configure --prefix=/usr --disable-static && make && make install
}
step_harfbuzz() {
  prep harfbuzz; tar -xf "$S5/harfbuzz-9.0.0.tar.xz"; xcd
  mes -Dfreetype=enabled -Dtests=disabled -Ddocs=disabled -Dglib=disabled -Dgobject=disabled -Dcairo=disabled -Dicu=disabled -Dchafa=disabled
}
step_fontconfig() {
  prep fontconfig; tar -xf "$S5/fontconfig-2.15.0.tar.xz"; xcd
  mes -Ddoc=disabled -Dtests=disabled
}
step_pixman() {
  prep pixman; tar -xf "$S5/pixman-0.43.4.tar.gz"; xcd
  mes -Dtests=disabled -Ddemos=disabled
}
step_libdrm() {
  prep libdrm; tar -xf "$S5/libdrm-2.4.123.tar.xz"; xcd
  mes -Dtests=false -Dinstall-test-programs=false -Dman-pages=disabled -Dvalgrind=disabled -Dudev=true
}
step_libxml2() {
  prep libxml2; tar -xf "$S5/libxml2-2.13.3.tar.xz"; xcd
  ./configure --prefix=/usr --disable-static --with-history && make && make install
}
step_libxkbcommon() {
  prep libxkbcommon; tar -xf "$S5/libxkbcommon-1.7.0.tar.xz"; xcd
  mes -Denable-x11=false -Denable-wayland=false -Denable-docs=false -Denable-bash-completion=false
}
step_xkeyboard_config() {
  prep xkeyboard-config; tar -xf "$S5/xkeyboard-config-2.42.tar.xz"; xcd
  mes -Dcompat-rules=true
}
step_libevdev() {
  prep libevdev; tar -xf "$S5/libevdev-1.13.2.tar.xz"; xcd
  mes -Dtests=disabled -Ddocumentation=disabled -Dtools=disabled
}
step_libdisplay_info() {
  prep libdisplay-info; tar -xf "$S5/libdisplay-info-0.2.0.tar.xz"; xcd
  mes
}
step_wayland() {
  prep wayland; tar -xf "$S5/wayland-1.23.1.tar.xz"; xcd
  mes -Ddocumentation=false -Dtests=false
}
step_wayland_protocols() {
  prep wayland-protocols; tar -xf "$S5/wayland-protocols-1.36.tar.xz"; xcd
  mes -Dtests=false
}
step_seatd() {
  prep seatd; tar -xf "$S5/seatd-0.8.0.tar.gz"; xcd
  mes -Dserver=disabled -Dman-pages=disabled -Dlibseat-logind=systemd -Dlibseat-seatd=disabled -Dlibseat-builtin=disabled
}
step_mtdev() {
  prep mtdev; tar -xf "$S5/mtdev.tar.xz"; xcd
  if [ ! -x ./configure ]; then NOCONFIGURE=1 ./autogen.sh || autoreconf -fi; fi
  ./configure --prefix=/usr --disable-static && make && make install
}
step_libinput() {
  prep libinput; tar -xf "$S5/libinput-1.26.2.tar.gz"; xcd
  mes -Dlibwacom=false -Dtests=false -Ddocumentation=false -Ddebug-gui=false
}

log "===== 阶段5 批次T1 开始 $(date) ====="
mkdir -p /build/s5
run libpng step_libpng
run freetype step_freetype
run harfbuzz step_harfbuzz
run fontconfig step_fontconfig
run pixman step_pixman
run libdrm step_libdrm
run libxml2 step_libxml2
run libxkbcommon step_libxkbcommon
run xkeyboard-config step_xkeyboard_config
run libevdev step_libevdev
run libdisplay-info step_libdisplay_info
run wayland step_wayland
run wayland-protocols step_wayland_protocols
run seatd step_seatd
run mtdev step_mtdev
run libinput step_libinput
rm -rf /build/s5
log "===== 阶段5 批次T1 全部完成 $(date) ====="