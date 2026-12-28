#!/bin/bash
# qianyu LFS 阶段 2：第 6 章临时工具 m4~xz + binutils(pass2) + gcc(pass2)
# 沿用阶段 1 的交叉工具链 ($LFS/tools)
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

mkdir -p "$BUILD" "$LOGD" "$LFS/.stage2"
LOG="$LOGD/s2-ch6.log"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }
done_() { [ -f "$LFS/.stage2/$1.done" ]; }
mark()  { touch "$LFS/.stage2/$1.done"; }
run_step() {
  name="$1"; shift
  if done_ "$name"; then log "SKIP  $name (已完成)"; return 0; fi
  log "START $name"
  if ( "$@" ) > "$LOGD/s2-$name.log" 2>&1; then
    mark "$name"; log "DONE  $name"
  else
    log "FAIL  $name （见 logs/s2-$name.log）"
    tail -5 "$LOGD/s2-$name.log" | sed 's/^/    | /' | tee -a "$LOG"
    exit 1
  fi
}

step_m4() {
  rm -rf "$BUILD/m4"; mkdir -p "$BUILD/m4"; cd "$BUILD/m4" || exit 1
  tar -xf "$SRC/m4-1.4.19.tar.xz"; cd m4-1.4.19 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_ncurses() {
  rm -rf "$BUILD/ncurses"; mkdir -p "$BUILD/ncurses"; cd "$BUILD/ncurses" || exit 1
  tar -xf "$SRC/ncurses-6.5.tar.gz"; cd ncurses-6.5 || exit 1
  sed -i s/mawk// configure
  mkdir build; pushd build || exit 1
  ../configure; make -C include; make -C progs tic
  popd || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess) \
              --mandir=/usr/share/man --with-manpage-format=normal \
              --with-shared --without-normal --with-cxx-shared \
              --without-debug --without-ada --disable-stripping
  make
  make DESTDIR=$LFS TIC_PATH=$(pwd)/build/progs/tic install
  ln -sv libncursesw.so $LFS/usr/lib/libncurses.so
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i $LFS/usr/include/curses.h
}

step_bash() {
  rm -rf "$BUILD/bash"; mkdir -p "$BUILD/bash"; cd "$BUILD/bash" || exit 1
  tar -xf "$SRC/bash-5.2.32.tar.gz"; cd bash-5.2.32 || exit 1
  ./configure --prefix=/usr --build=$(sh support/config.guess) --host=$LFS_TGT \
              --without-bash-malloc bash_cv_strtold_broken=no
  make
  make DESTDIR=$LFS install
  ln -sv bash $LFS/bin/sh
}

step_coreutils() {
  rm -rf "$BUILD/coreutils"; mkdir -p "$BUILD/coreutils"; cd "$BUILD/coreutils" || exit 1
  tar -xf "$SRC/coreutils-9.5.tar.xz"; cd coreutils-9.5 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess) \
              --enable-install-program=hostname --enable-no-install-program=kill,uptime
  make
  make DESTDIR=$LFS install
  mv -v $LFS/usr/bin/chroot $LFS/usr/sbin
  mkdir -pv $LFS/usr/share/man/man8
  mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' $LFS/usr/share/man/man8/chroot.8
}

step_diffutils() {
  rm -rf "$BUILD/diffutils"; mkdir -p "$BUILD/diffutils"; cd "$BUILD/diffutils" || exit 1
  tar -xf "$SRC/diffutils-3.10.tar.xz"; cd diffutils-3.10 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_file() {
  rm -rf "$BUILD/file"; mkdir -p "$BUILD/file"; cd "$BUILD/file" || exit 1
  tar -xf "$SRC/file-5.45.tar.gz"; cd file-5.45 || exit 1
  mkdir build; pushd build || exit 1
  ../configure --disable-bzlib --disable-libseccomp --disable-xzlib --disable-zlib
  make
  popd || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess)
  make FILE_COMPILE=$(pwd)/build/src/file
  make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/libmagic.la
}

step_findutils() {
  rm -rf "$BUILD/findutils"; mkdir -p "$BUILD/findutils"; cd "$BUILD/findutils" || exit 1
  tar -xf "$SRC/findutils-4.10.0.tar.xz"; cd findutils-4.10.0 || exit 1
  ./configure --prefix=/usr --localstatedir=/var/lib/locate --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_gawk() {
  rm -rf "$BUILD/gawk"; mkdir -p "$BUILD/gawk"; cd "$BUILD/gawk" || exit 1
  tar -xf "$SRC/gawk-5.3.0.tar.xz"; cd gawk-5.3.0 || exit 1
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_grep() {
  rm -rf "$BUILD/grep"; mkdir -p "$BUILD/grep"; cd "$BUILD/grep" || exit 1
  tar -xf "$SRC/grep-3.11.tar.xz"; cd grep-3.11 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_gzip() {
  rm -rf "$BUILD/gzip"; mkdir -p "$BUILD/gzip"; cd "$BUILD/gzip" || exit 1
  tar -xf "$SRC/gzip-1.13.tar.xz"; cd gzip-1.13 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT
  make; make DESTDIR=$LFS install
}

step_make() {
  rm -rf "$BUILD/make"; mkdir -p "$BUILD/make"; cd "$BUILD/make" || exit 1
  tar -xf "$SRC/make-4.4.1.tar.gz"; cd make-4.4.1 || exit 1
  ./configure --prefix=/usr --without-guile --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_patch() {
  rm -rf "$BUILD/patch"; mkdir -p "$BUILD/patch"; cd "$BUILD/patch" || exit 1
  tar -xf "$SRC/patch-2.7.6.tar.xz"; cd patch-2.7.6 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_sed() {
  rm -rf "$BUILD/sed"; mkdir -p "$BUILD/sed"; cd "$BUILD/sed" || exit 1
  tar -xf "$SRC/sed-4.9.tar.xz"; cd sed-4.9 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_tar() {
  rm -rf "$BUILD/tar"; mkdir -p "$BUILD/tar"; cd "$BUILD/tar" || exit 1
  tar -xf "$SRC/tar-1.35.tar.xz"; cd tar-1.35 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

step_xz() {
  rm -rf "$BUILD/xz"; mkdir -p "$BUILD/xz"; cd "$BUILD/xz" || exit 1
  tar -xf "$SRC/xz-5.6.2.tar.xz"; cd xz-5.6.2 || exit 1
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess) \
              --disable-static --docdir=/usr/share/doc/xz-5.6.2
  make; make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/liblzma.la
}

step_binutils2() {
  rm -rf "$BUILD/binutils-pass2"; mkdir -p "$BUILD/binutils-pass2"; cd "$BUILD/binutils-pass2" || exit 1
  tar -xf "$SRC/binutils-2.43.1.tar.xz"; cd binutils-2.43.1 || exit 1
  sed '6009s/$add_dir//' -i ltmain.sh
  mkdir -v build; cd build || exit 1
  ../configure --prefix=/usr --build=$(../config.guess) --host=$LFS_TGT \
               --disable-nls --enable-shared --enable-gprofng=no --disable-werror \
               --enable-64-bit-bfd --enable-new-dtags --enable-default-hash-style=gnu
  make
  make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
}

step_gcc2() {
  rm -rf "$BUILD/gcc-pass2"; mkdir -p "$BUILD/gcc-pass2"; cd "$BUILD/gcc-pass2" || exit 1
  tar -xf "$SRC/gcc-14.2.0.tar.xz"; cd gcc-14.2.0 || exit 1
  tar -xf "$SRC/mpfr-4.2.1.tar.xz" && mv -v mpfr-4.2.1 mpfr
  tar -xf "$SRC/gmp-6.3.0.tar.xz" && mv -v gmp-6.3.0 gmp
  tar -xf "$SRC/mpc-1.3.1.tar.gz" && mv -v mpc-1.3.1 mpc
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
  sed '/thread_header =/s/@.*@/gthr-posix.h/' -i libgcc/Makefile.in libstdc++-v3/include/Makefile.in
  mkdir -v build; cd build || exit 1
  ../configure --build=$(../config.guess) --host=$LFS_TGT --target=$LFS_TGT \
               LDFLAGS_FOR_TARGET=-L$PWD/$LFS_TGT/libgcc \
               --prefix=/usr --with-build-sysroot=$LFS \
               --enable-default-pie --enable-default-ssp --disable-nls \
               --disable-multilib --disable-libatomic --disable-libgomp \
               --disable-libquadmath --disable-libsanitizer --disable-libssp \
               --disable-libvtv --enable-languages=c,c++
  make
  make DESTDIR=$LFS install
  ln -sv gcc $LFS/usr/bin/cc
}

log "===== 阶段2 开始 $(date) ====="
run_step m4       step_m4
run_step ncurses  step_ncurses
run_step bash     step_bash
run_step coreutils step_coreutils
run_step diffutils step_diffutils
run_step file     step_file
run_step findutils step_findutils
run_step gawk     step_gawk
run_step grep     step_grep
run_step gzip     step_gzip
run_step make     step_make
run_step patch    step_patch
run_step sed      step_sed
run_step tar      step_tar
run_step xz       step_xz
run_step binutils2 step_binutils2
run_step gcc2     step_gcc2
log "===== 阶段2 全部完成 $(date) ====="