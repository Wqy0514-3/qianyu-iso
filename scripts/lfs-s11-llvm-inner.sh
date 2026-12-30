#!/bin/bash
# 重建 LLVM 19.1.7，补齐 AMDGPU / R600 / NVPTX 后端，使 Mesa 的 radeonsi/r600/nouveau 可编译
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
LOG=/tmp/s11-llvm.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

log "===== LLVM 19.1.7 多后端重建开始 $(date) ====="
rm -rf /build/s11/llvm
mkdir -p /build/s11/llvm/src
cd /build/s11/llvm || exit 1
log "解压 llvm-src.tar.xz"
tar -xf /sources/s5/llvm-src.tar.xz -C src --wildcards '*/llvm/*' --wildcards '*/cmake/*' 2>/dev/null || true
LL=$(find src -maxdepth 3 -type d -name llvm | head -1)
[ -n "$LL" ] || { log "找不到 llvm 源码目录"; exit 1; }
log "llvm src: $LL"
cmake -G Ninja -S "$LL" -B build \
  -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
  -DLLVM_TARGETS_TO_BUILD="X86;AMDGPU;NVPTX" -DLLVM_ENABLE_PROJECTS= \
  -DLLVM_BUILD_LLVM_DYLIB=ON -DLLVM_LINK_LLVM_DYLIB=ON \
  -DLLVM_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_INCLUDE_BENCHMARKS=OFF \
  -DLLVM_INCLUDE_DOCS=OFF -DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_ZSTD=OFF \
  -DLLVM_ENABLE_LIBXML2=OFF -DLLVM_ENABLE_TERMINFO=OFF -DLLVM_ENABLE_BINDINGS=OFF \
  -DLLVM_BUILD_TOOLS=ON -DLLVM_INSTALL_UTILS=ON -DLLVM_PARALLEL_LINK_JOBS=1 \
  -DLLVM_BUILD_UTILS=OFF -DLLVM_ENABLE_WARNINGS=OFF \
  > /tmp/s11-llvm-cmake.log 2>&1 || { log "cmake 配置失败"; tail -50 /tmp/s11-llvm-cmake.log; exit 1; }
log "cmake 配置完成，ninja 编译中"
ninja -C build -j6 > /tmp/s11-llvm-ninja.log 2>&1 || { log "ninja 失败"; tail -80 /tmp/s11-llvm-ninja.log; exit 1; }
log "编译完成，安装中"
ninja -C build install > /tmp/s11-llvm-install.log 2>&1 || { log "安装失败"; tail -40 /tmp/s11-llvm-install.log; exit 1; }
llvm-config --version | tee -a "$LOG"
llvm-config --targets-built | tee -a "$LOG"
log "===== LLVM 19.1.7 多后端重建完成 $(date) ====="