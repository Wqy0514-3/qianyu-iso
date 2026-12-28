#!/bin/bash
# qianyu LFS 阶段 4（第 8 章 批次 A，chroot 内执行）
# man-pages, iana-etc, glibc(终版), nsswitch/tz/ld.so, zlib, bzip2, xz, lz4, zstd,
# file, readline, m4, bc, flex, tcl, expect, dejagnu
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

step_man_pages() {
  prep man-pages; tar -xf /sources/man-pages-6.9.1.tar.xz; cd man-pages-6.9.1 || exit 1
  rm -v man3/crypt*
  make prefix=/usr install
}

step_iana_etc() {
  prep iana-etc; tar -xf /sources/iana-etc-20240806.tar.gz; cd iana-etc-20240806 || exit 1
  cp -v services protocols /etc
}

step_glibc() {
  prep glibc; tar -xf /sources/glibc-2.40.tar.xz; cd glibc-2.40 || exit 1
  patch -Np1 -i /sources/glibc-2.40-fhs-1.patch
  mkdir -v build; cd build || exit 1
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure --prefix=/usr \
               --disable-werror \
               --enable-kernel=4.19 \
               --enable-stack-protector=strong \
               --disable-nscd \
               libc_cv_slibdir=/usr/lib
  make
  touch /etc/ld.so.conf
  sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile
  rm -f /usr/sbin/nscd
  make DESTDIR=$PWD/dest install
  install -vm755 dest/usr/lib/*.so.* /usr/lib
  make install
  sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd
  localedef -i C -f UTF-8 C.UTF-8
  localedef -i en_US -f UTF-8 en_US.UTF-8
  localedef -i zh_CN -f UTF-8 zh_CN.UTF-8
  localedef -i zh_CN -f GB18030 zh_CN.GB18030
  localedef -i zh_TW -f UTF-8 zh_TW.UTF-8
  localedef -i zh_HK -f UTF-8 zh_HK.UTF-8
  make localedata/install-locales
  localedef -i C -f UTF-8 C.UTF-8
  localedef -i ja_JP -f SHIFT_JIS ja_JP.SJIS 2>/dev/null || true
}

step_glibc_config() {
  cat > /etc/nsswitch.conf << 'EOF'
# Begin /etc/nsswitch.conf
passwd: files systemd
group: files systemd
shadow: files systemd
hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files
protocols: files
services: files
ethers: files
rpc: files
# End /etc/nsswitch.conf
EOF
  # 时区数据
  prep tzdata
  tar -xf /sources/tzdata2024a.tar.gz
  ZONEINFO=/usr/share/zoneinfo
  mkdir -pv "$ZONEINFO"/{posix,right}
  for tz in etcetera southamerica northamerica europe africa antarctica asia australasia backward; do
    zic -L /dev/null   -d "$ZONEINFO"       "$tz"
    zic -L /dev/null   -d "$ZONEINFO/posix" "$tz"
    zic -L leapseconds -d "$ZONEINFO/right" "$tz"
  done
  cp -v zone.tab zone1970.tab iso3166.tab "$ZONEINFO"
  zic -d "$ZONEINFO" -p America/New_York
  unset ZONEINFO
  ln -sfv /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
  echo "Asia/Shanghai" > /etc/timezone
  # 动态链接器配置
  cat > /etc/ld.so.conf << 'EOF'
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib

# Add an include directory
include /etc/ld.so.conf.d/*.conf
# End /etc/ld.so.conf
EOF
  mkdir -pv /etc/ld.so.conf.d
  ldconfig
}

step_zlib() {
  prep zlib; tar -xf /sources/zlib-1.3.1.tar.gz; cd zlib-1.3.1 || exit 1
  ./configure --prefix=/usr
  make
  make check
  make install
  rm -fv /usr/lib/libz.a
}

step_bzip2() {
  prep bzip2; tar -xf /sources/bzip2-1.0.8.tar.gz; cd bzip2-1.0.8 || exit 1
  patch -Np1 -i /sources/bzip2-1.0.8-install_docs-1.patch
  sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
  sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
  make -f Makefile-libbz2_so
  make clean
  make
  make PREFIX=/usr install
  cp -av libbz2.so.* /usr/lib
  ln -sv libbz2.so.1.0.8 /usr/lib/libbz2.so
  cp -v bzip2-shared /usr/bin/bzip2
  for i in /usr/bin/{bzcat,bunzip2}; do ln -sfv bzip2 "$i"; done
  rm -fv /usr/lib/libbz2.a
}

step_xz() {
  prep xz; tar -xf /sources/xz-5.6.2.tar.xz; cd xz-5.6.2 || exit 1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/xz-5.6.2
  make
  make check
  make install
}

step_lz4() {
  prep lz4; tar -xf /sources/lz4-1.10.0.tar.gz; cd lz4-1.10.0 || exit 1
  make BUILD_STATIC=no PREFIX=/usr
  make -j1 check
  make BUILD_STATIC=no PREFIX=/usr install
}

step_zstd() {
  prep zstd; tar -xf /sources/zstd-1.5.6.tar.gz; cd zstd-1.5.6 || exit 1
  make prefix=/usr
  make check
  make prefix=/usr install
  rm -v /usr/lib/libzstd.a
}

step_file() {
  prep file; tar -xf /sources/file-5.45.tar.gz; cd file-5.45 || exit 1
  ./configure --prefix=/usr
  make
  make check
  make install
}

step_readline() {
  prep readline; tar -xf /sources/readline-8.2.13.tar.gz; cd readline-8.2.13 || exit 1
  sed -i '/MV.*old/d' Makefile.in
  sed -i '/{OLDSUFF}/c:' support/shlib-install
  sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
  ./configure --prefix=/usr --disable-static --with-curses \
              --docdir=/usr/share/doc/readline-8.2.13
  make SHLIB_LIBS="-lncursesw"
  make SHLIB_LIBS="-lncursesw" install
  install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.2.13
}

step_m4() {
  prep m4; tar -xf /sources/m4-1.4.19.tar.xz; cd m4-1.4.19 || exit 1
  ./configure --prefix=/usr
  make
  make check
  make install
}

step_bc() {
  prep bc; tar -xf /sources/bc-6.7.6.tar.xz; cd bc-6.7.6 || exit 1
  CC=gcc ./configure --prefix=/usr -G -O3 -r
  make
  make test
  make install
}

step_flex() {
  prep flex; tar -xf /sources/flex-2.6.4.tar.gz; cd flex-2.6.4 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/flex-2.6.4 --disable-static
  make
  make check
  make install
  ln -sv flex /usr/bin/lex
  ln -sv flex.1 /usr/share/man/man1/lex.1
}

step_tcl() {
  prep tcl
  tar -xf /sources/tcl8.6.14-src.tar.gz
  cp -v /sources/tcl8.6.14-html.tar.gz .
  cd tcl8.6.14 || exit 1
  SRCDIR=$(pwd)
  cd unix || exit 1
  ./configure --prefix=/usr --mandir=/usr/share/man --disable-rpath
  make
  sed -e "s|$SRCDIR/unix|/usr/lib|" \
      -e "s|$SRCDIR|/usr/include|" \
      -i tclConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.7|/usr/lib/tdbc1.1.7|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.7/generic|/usr/include|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.7/library|/usr/lib/tcl8.6|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.7|/usr/include|" \
      -i pkgs/tdbc1.1.7/tdbcConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/itcl4.2.4|/usr/lib/itcl4.2.4|" \
      -e "s|$SRCDIR/pkgs/itcl4.2.4/generic|/usr/include|" \
      -e "s|$SRCDIR/pkgs/itcl4.2.4|/usr/include|" \
      -i pkgs/itcl4.2.4/itclConfig.sh
  unset SRCDIR
  make test
  make install
  chmod -v u+w /usr/lib/libtcl8.6.so
  make install-private-headers
  ln -sfv tclsh8.6 /usr/bin/tclsh
  mv /usr/share/man/man3/{Thread,Tcl_Thread}.3
  cd .. || exit 1
  tar -xf ../tcl8.6.14-html.tar.gz --strip-components=1
  mkdir -v -p /usr/share/doc/tcl-8.6.14
  cp -v -r ./html/* /usr/share/doc/tcl-8.6.14
}

step_expect() {
  prep expect; tar -xf /sources/expect5.45.4.tar.gz; cd expect5.45.4 || exit 1
  patch -Np1 -i /sources/expect-5.45.4-gcc14-1.patch
  ./configure --prefix=/usr --with-tcl=/usr/lib --enable-shared \
              --disable-rpath --mandir=/usr/share/man --with-tclinclude=/usr/include
  make
  make test
  make install
  ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
}

step_dejagnu() {
  prep dejagnu; tar -xf /sources/dejagnu-1.6.3.tar.gz; cd dejagnu-1.6.3 || exit 1
  mkdir -v build; cd build || exit 1
  ../configure --prefix=/usr
  makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
  makeinfo --plaintext       -o doc/dejagnu.txt  ../doc/dejagnu.texi
  make check
  make install
  install -v -dm755  /usr/share/doc/dejagnu-1.6.3
  install -v -m644   doc/dejagnu.{html,txt} /usr/share/doc/dejagnu-1.6.3
}

log "===== 第8章 批次A 开始 $(date) ====="
mkdir -p /build
run man-pages  step_man_pages
run iana-etc   step_iana_etc
run glibc      step_glibc
run glibc-conf step_glibc_config
run zlib       step_zlib
run bzip2      step_bzip2
run xz         step_xz
run lz4        step_lz4
run zstd       step_zstd
run file       step_file
run readline   step_readline
run m4         step_m4
run bc         step_bc
run flex       step_flex
run tcl        step_tcl
run expect     step_expect
run dejagnu    step_dejagnu
rm -rf /build
log "===== 第8章 批次A 全部完成 $(date) ====="