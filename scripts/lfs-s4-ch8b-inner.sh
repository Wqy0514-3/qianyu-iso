#!/bin/bash
# qianyu LFS 阶段 4（第 8 章 批次 B，chroot 内执行）
# pkgconf, binutils(终版), gmp, mpfr, mpc, attr, acl, libcap, libxcrypt, shadow,
# gcc(终版), ncurses(终版), sed(终版), psmisc, gettext(终版), bison(终版), grep(终版),
# bash(终版), libtool, gdbm, gperf, expat
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }
done_() { [ -f "/tmp/ch8-$1.done" ]; }
mark()  { touch "/tmp/ch8-$1.done"; }
run() {
  name="$1"; shift
  if done_ "$name"; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch8-$name.log" 2>&1; then
    mark "$name"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -12 "/tmp/ch8-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/$1"; mkdir -p "/build/$1"; cd "/build/$1" || exit 1; }

step_pkgconf() {
  prep pkgconf; tar -xf /sources/pkgconf-2.3.0.tar.xz; cd pkgconf-2.3.0 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/pkgconf-2.3.0
  make; make install
  ln -sv pkgconf /usr/bin/pkg-config
  ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
}

step_binutils() {
  prep binutils; tar -xf /sources/binutils-2.43.1.tar.xz; cd binutils-2.43.1 || exit 1
  mkdir -v build; cd build || exit 1
  ../configure --prefix=/usr --sysconfdir=/etc --enable-gold --enable-ld=default \
               --enable-plugins --enable-shared --disable-werror --enable-64-bit-bfd \
               --enable-new-dtags --with-system-zlib --enable-default-hash-style=gnu
  make tooldir=/usr
  make tooldir=/usr install
  rm -fv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a
}

step_gmp() {
  prep gmp; tar -xf /sources/gmp-6.3.0.tar.xz; cd gmp-6.3.0 || exit 1
  ./configure --prefix=/usr --enable-cxx --disable-static --docdir=/usr/share/doc/gmp-6.3.0
  make; make html; make install; make install-html
}

step_mpfr() {
  prep mpfr; tar -xf /sources/mpfr-4.2.1.tar.xz; cd mpfr-4.2.1 || exit 1
  ./configure --prefix=/usr --disable-static --enable-thread-safe --docdir=/usr/share/doc/mpfr-4.2.1
  make; make html; make install; make install-html
}

step_mpc() {
  prep mpc; tar -xf /sources/mpc-1.3.1.tar.gz; cd mpc-1.3.1 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpc-1.3.1
  make; make html; make install; make install-html
}

step_attr() {
  prep attr; tar -xf /sources/attr-2.5.2.tar.gz; cd attr-2.5.2 || exit 1
  ./configure --prefix=/usr --disable-static --sysconfdir=/etc --docdir=/usr/share/doc/attr-2.5.2
  make; make install
}

step_acl() {
  prep acl; tar -xf /sources/acl-2.3.2.tar.xz; cd acl-2.3.2 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/acl-2.3.2
  make; make install
}

step_libcap() {
  prep libcap; tar -xf /sources/libcap-2.70.tar.xz; cd libcap-2.70 || exit 1
  sed -i '/install -m.*STA/d' libcap/Makefile
  make prefix=/usr lib=lib
  make prefix=/usr lib=lib install
}

step_libxcrypt() {
  prep libxcrypt; tar -xf /sources/libxcrypt-4.4.36.tar.xz; cd libxcrypt-4.4.36 || exit 1
  ./configure --prefix=/usr --enable-hashes=strong,glibc --enable-obsolete-api=no \
              --disable-static --disable-failure-tokens
  make; make install
}

step_shadow() {
  prep shadow; tar -xf /sources/shadow-4.16.0.tar.xz; cd shadow-4.16.0 || exit 1
  sed -i 's/groups$(EXEEXT) //' src/Makefile.in
  find man -name Makefile.in -exec sed -i 's/groups\.1 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/passwd\.5 / /' {} \;
  sed -e 's:#ENCRYPT_METHOD DES:ENCRYPT_METHOD YESCRYPT:' \
      -e 's:/var/spool/mail:/var/mail:' \
      -e '/PATH=/{s@/sbin:@@;s@/bin:@@}' \
      -i etc/login.defs
  touch /usr/bin/passwd
  ./configure --sysconfdir=/etc --disable-static --with-{b,yes}crypt \
              --without-libbsd --with-group-name-max-length=32
  make
  make exec_prefix=/usr install
  make -C man install-man
  # 8.28.2 配置 shadow
  pwconv
  grpconv
  mkdir -p /etc/default
  useradd -D --gid 999
  sed -i '/MAIL/s/yes/no/' /etc/default/useradd
}

step_gcc() {
  prep gcc; tar -xf /sources/gcc-14.2.0.tar.xz; cd gcc-14.2.0 || exit 1
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
  mkdir -v build; cd build || exit 1
  ../configure --prefix=/usr LD=ld --enable-languages=c,c++ --enable-default-pie \
               --enable-default-ssp --enable-host-pie --disable-multilib \
               --disable-bootstrap --disable-fixincludes --with-system-zlib
  make
  make install
  chown -v -R root:root /usr/lib/gcc/$(gcc -dumpmachine)/14.2.0/include{,-fixed}
  ln -svr /usr/bin/cpp /usr/lib
  ln -sv gcc.1 /usr/share/man/man1/cc.1
  ln -sfv ../../libexec/gcc/$(gcc -dumpmachine)/14.2.0/liblto_plugin.so /usr/lib/bfd-plugins/
  echo 'int main(){}' > dummy.c
  cc dummy.c -v -Wl,--verbose &> dummy.log
  readelf -l a.out | grep ': /lib'
  rm -v dummy.c a.out dummy.log
  mkdir -pv /usr/share/gdb/auto-load/usr/lib
  mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
}

step_ncurses() {
  prep ncurses; tar -xf /sources/ncurses-6.5.tar.gz; cd ncurses-6.5 || exit 1
  ./configure --prefix=/usr --mandir=/usr/share/man --with-shared --without-debug \
              --without-normal --with-cxx-shared --enable-pc-files \
              --with-pkg-config-libdir=/usr/lib/pkgconfig
  make
  make DESTDIR=$PWD/dest install
  install -vm755 dest/usr/lib/libncursesw.so.6.5 /usr/lib
  rm -v dest/usr/lib/libncursesw.so.6.5
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i dest/usr/include/curses.h
  cp -av dest/* /
  for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc /usr/lib/pkgconfig/${lib}.pc
  done
  ln -sfv libncursesw.so /usr/lib/libcurses.so
  cp -v -R doc -T /usr/share/doc/ncurses-6.5
  make distclean
  ./configure --prefix=/usr --with-shared --without-normal --without-debug \
              --without-cxx-binding --with-abi-version=5
  make sources libs
  cp -av lib/lib*.so.5* /usr/lib
}

step_sed() {
  prep sed; tar -xf /sources/sed-4.9.tar.xz; cd sed-4.9 || exit 1
  ./configure --prefix=/usr
  make
  make html
  make install
  install -d -m755 /usr/share/doc/sed-4.9
  install -m644 doc/sed.html /usr/share/doc/sed-4.9
}

step_psmisc() {
  prep psmisc; tar -xf /sources/psmisc-23.7.tar.xz; cd psmisc-23.7 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_gettext() {
  prep gettext; tar -xf /sources/gettext-0.22.5.tar.xz; cd gettext-0.22.5 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/gettext-0.22.5
  make; make install
  chmod -v 0755 /usr/lib/preloadable_libintl.so
}

step_bison() {
  prep bison; tar -xf /sources/bison-3.8.2.tar.xz; cd bison-3.8.2 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make; make install
}

step_grep() {
  prep grep; tar -xf /sources/grep-3.11.tar.xz; cd grep-3.11 || exit 1
  sed -i "s/echo/#echo/" src/egrep.sh
  ./configure --prefix=/usr
  make; make install
}

step_bash() {
  prep bash; tar -xf /sources/bash-5.2.32.tar.gz; cd bash-5.2.32 || exit 1
  ./configure --prefix=/usr --without-bash-malloc --with-installed-readline \
              bash_cv_strtold_broken=no --docdir=/usr/share/doc/bash-5.2.32
  make; make install
}

step_libtool() {
  prep libtool; tar -xf /sources/libtool-2.4.7.tar.xz; cd libtool-2.4.7 || exit 1
  ./configure --prefix=/usr
  make; make install
  rm -fv /usr/lib/libltdl.a
}

step_gdbm() {
  prep gdbm; tar -xf /sources/gdbm-1.24.tar.gz; cd gdbm-1.24 || exit 1
  ./configure --prefix=/usr --disable-static --enable-libgdbm-compat
  make; make install
}

step_gperf() {
  prep gperf; tar -xf /sources/gperf-3.1.tar.gz; cd gperf-3.1 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.1
  make; make install
}

step_expat() {
  prep expat; tar -xf /sources/expat-2.6.2.tar.xz; cd expat-2.6.2 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/expat-2.6.2
  make; make install
  install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.6.2
}

log "===== 第8章 批次B 开始 $(date) ====="
mkdir -p /build
run pkgconf   step_pkgconf
run binutils  step_binutils
run gmp       step_gmp
run mpfr      step_mpfr
run mpc       step_mpc
run attr      step_attr
run acl       step_acl
run libcap    step_libcap
run libxcrypt step_libxcrypt
run shadow    step_shadow
run gcc       step_gcc
run ncurses   step_ncurses
run sed       step_sed
run psmisc    step_psmisc
run gettext   step_gettext
run bison     step_bison
run grep      step_grep
run bash      step_bash
run libtool   step_libtool
run gdbm      step_gdbm
run gperf     step_gperf
run expat     step_expat
rm -rf /build
log "===== 第8章 批次B 全部完成 $(date) ====="