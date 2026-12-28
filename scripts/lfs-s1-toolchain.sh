#!/bin/bash
# qianyu LFS 阶段 1：交叉工具链（LFS 12.2 systemd 第 5 章）
# binutils(pass1) -> gcc(pass1) -> Linux 6.8.12 头文件 -> glibc -> libstdc++
# 可断点续跑：$LFS/.stage1/<name>.done 标记已完成的步骤
set -u
export LFS=/root/qianyu-lfs/lfs
export SRC=/root/qianyu-lfs/sources
export BUILD=/root/qianyu-lfs/build
export LOGD=/root/qianyu-lfs/logs
export LFS_TGT=x86_64-lfs-linux-gnu
export LC_ALL=POSIX
export CONFIG_SITE=$LFS/usr/share/config.site
export PATH=$LFS/tools/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export MAKEFLAGS=-j6
unset CFLAGS CXXFLAGS LDFLAGS 2>/dev/null

mkdir -p "$BUILD" "$LOGD" "$LFS/.stage1" "$LFS/tools"
LOG="$LOGD/s1-toolchain.log"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }
done_() { [ -f "$LFS/.stage1/$1.done" ]; }
mark()  { touch "$LFS/.stage1/$1.done"; }

run_step() {
  name="$1"; shift
  if done_ "$name"; then log "SKIP  $name (已完成)"; return 0; fi
  log "START $name"
  if ( "$@" ) > "$LOGD/s1-$name.log" 2>&1; then
    mark "$name"; log "DONE  $name"
  else
    log "FAIL  $name rc=$? （见 logs/s1-$name.log）"
    tail -5 "$LOGD/s1-$name.log" | sed 's/^/    | /' | tee -a "$LOG"
    exit 1
  fi
}

prepare_dirs() {
  mkdir -pv "$LFS"/{etc,var} "$LFS"/usr/{bin,lib,sbin} "$LFS/tools" "$LFS/lib64"
  for i in bin lib sbin; do [ -e "$LFS/$i" ] || ln -sv "usr/$i" "$LFS/$i"; done
}

step_binutils1() {
  rm -rf "$BUILD/binutils-pass1"; mkdir -p "$BUILD/binutils-pass1"; cd "$BUILD/binutils-pass1" || exit 1
  tar -xf "$SRC/binutils-2.43.1.tar.xz"
  cd binutils-2.43.1 || exit 1
  mkdir -v build && cd build || exit 1
  ../configure --prefix="$LFS/tools" \
               --with-sysroot="$LFS" \
               --target="$LFS_TGT" \
               --disable-nls \
               --enable-gprofng=no \
               --disable-werror \
               --enable-new-dtags \
               --enable-default-hash-style=gnu
  make
  make install
}

step_gcc1() {
  rm -rf "$BUILD/gcc-pass1"; mkdir -p "$BUILD/gcc-pass1"; cd "$BUILD/gcc-pass1" || exit 1
  tar -xf "$SRC/gcc-14.2.0.tar.xz"
  cd gcc-14.2.0 || exit 1
  tar -xf "$SRC/mpfr-4.2.1.tar.xz" && mv -v mpfr-4.2.1 mpfr
  tar -xf "$SRC/gmp-6.3.0.tar.xz" && mv -v gmp-6.3.0 gmp
  tar -xf "$SRC/mpc-1.3.1.tar.gz" && mv -v mpc-1.3.1 mpc
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
  mkdir -v build && cd build || exit 1
  ../configure --target="$LFS_TGT" \
               --prefix="$LFS/tools" \
               --with-glibc-version=2.40 \
               --with-sysroot="$LFS" \
               --with-newlib \
               --without-headers \
               --enable-default-pie \
               --enable-default-ssp \
               --disable-nls \
               --disable-shared \
               --disable-multilib \
               --disable-threads \
               --disable-libatomic \
               --disable-libgomp \
               --disable-libquadmath \
               --disable-libssp \
               --disable-libvtv \
               --disable-libstdcxx \
               --enable-languages=c,c++
  make
  make install
  cd .. || exit 1
  cat gcc/limitx.h gcc/glimits.h gcc/limity.h > "$(dirname "$("$LFS_TGT-gcc" -print-libgcc-file-name)")/include/limits.h"
}

step_headers() {
  rm -rf "$BUILD/headers"; mkdir -p "$BUILD/headers"; cd "$BUILD/headers" || exit 1
  tar -xf "$SRC/linux-6.8.12.tar.xz"
  cd linux-6.8.12 || exit 1
  make mrproper
  make headers
  find usr/include -type f ! -name '*.h' -delete
  cp -rv usr/include "$LFS/usr"
}

step_glibc() {
  rm -rf "$BUILD/glibc"; mkdir -p "$BUILD/glibc"; cd "$BUILD/glibc" || exit 1
  tar -xf "$SRC/glibc-2.40.tar.xz"
  cd glibc-2.40 || exit 1
  ln -sfv ../lib/ld-linux-x86-64.so.2 "$LFS/lib64"
  ln -sfv ../lib/ld-linux-x86-64.so.2 "$LFS/lib64/ld-lsb-x86-64.so.3"
  patch -Np1 -i "$SRC/glibc-2.40-fhs-1.patch"
  mkdir -v build && cd build || exit 1
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure --prefix=/usr \
               --host="$LFS_TGT" \
               --build="$(../scripts/config.guess)" \
               --enable-kernel=4.19 \
               --with-headers="$LFS/usr/include" \
               --disable-nscd \
               libc_cv_slibdir=/usr/lib
  make
  make DESTDIR="$LFS" install
  sed '/RTLDLIST=/s@/usr@@g' -i "$LFS/usr/bin/ldd"
  echo 'int main(){}' | "$LFS_TGT-gcc" -xc -
  readelf -l a.out | grep ld-linux
  rm -v a.out
}

step_libstdcxx() {
  cd "$BUILD/gcc-pass1/gcc-14.2.0" || exit 1
  rm -rf build; mkdir -v build; cd build || exit 1
  ../libstdc++-v3/configure --host="$LFS_TGT" \
               --build="$(../config.guess)" \
               --prefix=/usr \
               --disable-multilib \
               --disable-nls \
               --disable-libstdcxx-pch \
               --with-gxx-include-dir="/tools/$LFS_TGT/include/c++/14.2.0"
  make
  make DESTDIR="$LFS" install
  rm -v "$LFS"/usr/lib/lib{stdc++{,exp,fs},supc++}.la
}

log "===== 阶段1 开始 $(date) ====="
prepare_dirs
run_step binutils1 step_binutils1
run_step gcc1      step_gcc1
run_step headers   step_headers
run_step glibc     step_glibc
run_step libstdcxx step_libstdcxx
log "===== 阶段1 全部完成 $(date) ====="
ls -la "$LFS/tools/bin" | head -20 | tee -a "$LOG"