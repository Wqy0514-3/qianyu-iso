#!/bin/bash
# qianyu 阶段 5 批次 T2：mako(Python 模块) -> mesa(软件渲染, Wayland/EGL/GLES/GBM) -> wlroots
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

step_mako() {
  prep mako; tar -xf "$S5/mako-src.tar.gz"; xcd
  pip3 install --no-index --no-build-isolation --no-deps . || python3 setup.py install
  python3 -c 'import mako; print("mako", mako.__version__)'
}
step_pyyaml() {
  prep pyyaml; tar -xf "$S5/pyyaml.tar.gz"; xcd
  pip3 install --no-index --no-build-isolation --no-deps . || PYTHONPATH=/usr/lib/python3/site-packages true
  python3 -c 'import yaml; print("pyyaml", yaml.__version__)'
}
step_wp144() {
  # 用 wayland-protocols 1.44 覆盖 T1 装的 1.36（mesa 25 要求 >= 1.41）
  prep wp144; tar -xf "$S5/wayland-protocols-new.tar.xz"; xcd
  meson setup build --prefix=/usr --buildtype=release -Dtests=false && ninja -C build && ninja -C build install
  pkg-config --modversion wayland-protocols
}
step_mesa() {
  prep mesa; tar -xf "$S5/mesa-24.2.4.tar.xz"; xcd
  mes -Dplatforms=wayland -Dgallium-drivers=softpipe -Dvulkan-drivers= \
      -Dglx=disabled -Degl=enabled -Dgles1=disabled -Dgles2=enabled -Dgbm=enabled \
      -Dllvm=disabled -Dvalgrind=disabled \
      -Dgallium-va=disabled -Dgallium-vdpau=disabled \
      -Dtools= -Dzstd=enabled -Dexpat=enabled -Dbuild-tests=false
}
step_hwdata() {
  # wlroots 0.18 的 drm 后端要求 pkg-config 能找到 hwdata（pnp.ids + hwdata.pc）
  prep hwdata; tar -xf "$S5/hwdata.tar.xz"; xcd
  ./configure --prefix=/usr --datarootdir=/usr/share && make install
  pkg-config --modversion hwdata; pkg-config --variable=pkgdatadir hwdata
}
step_wlroots() {
  prep wlroots; tar -xf "$S5/wlroots-0.18.1.tar.bz2"; xcd
  mes -Drenderers=gles2 -Dbackends=drm,libinput -Dxwayland=disabled -Dexamples=false \
      -Dxcb-errors=disabled -Dcolor-management=disabled -Dlibliftoff=disabled -Dsession=enabled
}

log "===== 阶段5 批次T2 开始 $(date) ====="
mkdir -p /build/s5
run mako step_mako
run pyyaml step_pyyaml
run wp144 step_wp144
run mesa step_mesa
run hwdata step_hwdata
run wlroots step_wlroots
rm -rf /build/s5
log "===== 阶段5 批次T2 全部完成 $(date) ====="