#!/bin/bash
# qianyu 阶段 5 批次 T4：cmake -> LLVM 19 -> 重建 mesa（llvmpipe + softpipe + svga，启用 LLVM）
# 目的：VirtualBox 的 VMSVGA 显卡（内核驱动 vmwgfx）需要 mesa 的 svga 驱动，而 svga/llvmpipe 都依赖 LLVM；
#       同时 llvmpipe 多线程软件光栅比 softpipe 快很多，桌面/浏览器渲染更流畅。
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

step_cmake() {
  prep cmake; tar -xf "$S5/cmake-src.tar.gz"; xcd
  ./bootstrap --prefix=/usr --parallel=6 -- -DCMAKE_BUILD_TYPE=Release -DCMAKE_USE_OPENSSL=OFF -DBUILD_TESTING=OFF -DCMAKE_USE_SYSTEM_LIBARCHIVE=OFF
  make -j6 && make install
  cmake --version
}
step_llvm() {
  prep llvm; mkdir -p src
  tar -xf "$S5/llvm-src.tar.xz" -C src --wildcards '*/llvm/*' --wildcards '*/cmake/*' 2>/dev/null || true
  local ll=$(find src -maxdepth 3 -type d -name llvm | head -1)
  [ -n "$ll" ] || { echo "找不到 llvm 源码目录"; ls src | head; exit 1; }
  echo "llvm src: $ll"
  cmake -G Ninja -S "$ll" -B build \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
    -DLLVM_TARGETS_TO_BUILD=X86 -DLLVM_ENABLE_PROJECTS= \
    -DLLVM_BUILD_LLVM_DYLIB=ON -DLLVM_LINK_LLVM_DYLIB=ON \
    -DLLVM_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_INCLUDE_BENCHMARKS=OFF \
    -DLLVM_INCLUDE_DOCS=OFF -DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_ZSTD=OFF \
    -DLLVM_ENABLE_LIBXML2=OFF -DLLVM_ENABLE_TERMINFO=OFF -DLLVM_ENABLE_BINDINGS=OFF \
    -DLLVM_BUILD_TOOLS=ON -DLLVM_INSTALL_UTILS=ON -DLLVM_PARALLEL_LINK_JOBS=1 \
    -DLLVM_BUILD_UTILS=OFF -DLLVM_ENABLE_WARNINGS=OFF || { echo "cmake configure 失败"; tail -40 build/CMakeFiles/CMakeError.log 2>/dev/null; exit 1; }
  ninja -C build -j5
  ninja -C build install
  llvm-config --version
  ls -l /usr/lib/libLLVM-*.so* | head -3
}
step_mesa_llvm() {
  prep mesa; tar -xf "$S5/mesa-24.2.4.tar.xz"; xcd
  meson setup build --prefix=/usr --buildtype=release \
      -Dplatforms=wayland -Dgallium-drivers=llvmpipe,softpipe,svga -Dvulkan-drivers= \
      -Dglx=disabled -Degl=enabled -Dgles1=disabled -Dgles2=enabled -Dgbm=enabled \
      -Dllvm=enabled -Dshared-llvm=enabled -Dvalgrind=disabled -Dcpp_rtti=false \
      -Dgallium-va=disabled -Dgallium-vdpau=disabled \
      -Dtools= -Dzstd=enabled -Dexpat=enabled -Dbuild-tests=false || exit 1
  ninja -C build -j5 || exit 1
  ninja -C build install || exit 1
  grep -i "llvm" build/meson-logs/meson-log.txt | grep -i "found\|version" | head -5
  ls -l /usr/lib/libgallium-*.so /usr/lib/libEGL.so.1.0.0 | head
  # 注意：-Dshared-llvm=enabled 时 libgallium 动态链接 libLLVM.so.19.1，体积只有 ~21MB 属正常，需按 ldd 判断
  ldd /usr/lib/libgallium-*.so | grep -q "libLLVM" || { echo "libgallium 未链接 libLLVM"; exit 1; }
  strings /usr/lib/libgallium-*.so | grep -q "^vmwgfx$" || { echo "libgallium 缺少 vmwgfx(svga) 驱动"; exit 1; }
  strings /usr/lib/libgallium-*.so | grep -q "^llvmpipe$" || { echo "libgallium 缺少 llvmpipe 驱动"; exit 1; }
}

log "===== 阶段5 批次T4 开始 $(date) ====="
mkdir -p /build/s5
run cmake step_cmake
run llvm19 step_llvm
run mesa2 step_mesa_llvm
log "===== 阶段5 批次T4 全部完成 $(date) ====="