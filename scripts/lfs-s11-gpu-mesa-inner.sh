#!/bin/bash
# 在 LFS chroot 内重建 Mesa 24.2.4，加入 AMD / Intel / NVIDIA 开源显卡用户态驱动
# Gallium: radeonsi (AMD GCN+), crocus (Intel Gen4-7.5), nouveau (NVIDIA), swrast/llvmpipe + svga (软件/虚拟化)
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
LOG=/tmp/s11-gpu.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

log "===== Mesa 24.2.4 开源显卡驱动构建开始 $(date) ====="
rm -rf /build/s11/mesa
mkdir -p /build/s11/mesa
cd /build/s11/mesa || exit 1
log "解压 mesa-24.2.4-real.tar.xz"
tar -xf /sources/s5/mesa-24.2.4-real.tar.xz || { log "解压失败"; exit 1; }
cd mesa-24.2.4 || exit 1
log "meson setup"
meson setup build --prefix=/usr --buildtype=release \
  -Dplatforms=wayland \
  -Dgallium-drivers=swrast,svga,radeonsi,crocus,nouveau \
  -Dvulkan-drivers= \
  -Dglx=disabled -Degl=enabled -Dgles1=disabled -Dgles2=enabled -Dgbm=enabled \
  -Dllvm=enabled -Dshared-llvm=enabled -Dvalgrind=disabled -Dcpp_rtti=false \
  -Dgallium-va=disabled -Dgallium-vdpau=disabled -Dgallium-opencl=disabled -Dgallium-rusticl=false \
  -Dtools= -Dzstd=enabled -Dexpat=enabled -Dbuild-tests=false \
  > /tmp/s11-gpu-meson.log 2>&1 || { log "meson setup 失败"; tail -60 /tmp/s11-gpu-meson.log; exit 1; }
log "meson setup 完成，开始 ninja 编译"
ninja -C build -j6 > /tmp/s11-gpu-ninja.log 2>&1 || { log "ninja 编译失败"; tail -80 /tmp/s11-gpu-ninja.log; exit 1; }
log "编译完成，开始安装"
ninja -C build install > /tmp/s11-gpu-install.log 2>&1 || { log "安装失败"; tail -40 /tmp/s11-gpu-install.log; exit 1; }
log "校验安装结果"
ls -lh /usr/lib/libgallium-*.so /usr/lib/libEGL.so.1.0.0 2>&1 | tee -a "$LOG"
for drv in llvmpipe vmwgfx swrast radeonsi crocus nouveau; do
  if strings /usr/lib/libgallium-*.so | grep -q "^${drv}$"; then
    log "OK gallium: $drv"
  else
    log "MISSING gallium: $drv"
  fi
done
log "===== Mesa 24.2.4 开源显卡驱动构建完成 $(date) ====="