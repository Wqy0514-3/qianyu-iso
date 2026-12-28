#!/bin/bash
# qianyu LFS 阶段 4（第 8 章 批次 C，chroot 内执行）
# inetutils, less, perl(终版), XML::Parser, intltool, autoconf, automake, openssl,
# libelf, libffi, Python(终版), flit-core, wheel, setuptools, ninja, meson,
# coreutils(终版), check, diffutils(终版), gawk(终版), findutils(终版), groff,
# grub, gzip(终版), iproute2, kbd, libpipeline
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

step_inetutils() {
  prep inetutils; tar -xf /sources/inetutils-2.5.tar.xz; cd inetutils-2.5 || exit 1
  sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
  ./configure --prefix=/usr --bindir=/usr/bin --localstatedir=/var \
              --disable-logger --disable-whois --disable-rcp --disable-rexec \
              --disable-rlogin --disable-rsh --disable-servers
  make; make install
  mv -v /usr/bin/ifconfig /usr/sbin/ifconfig
}

step_less() {
  prep less; tar -xf /sources/less-661.tar.gz; cd less-661 || exit 1
  ./configure --prefix=/usr --sysconfdir=/etc
  make; make install
}

step_perl() {
  prep perl; tar -xf /sources/perl-5.40.0.tar.xz; cd perl-5.40.0 || exit 1
  export BUILD_ZLIB=False
  export BUILD_BZIP2=0
  sh Configure -des \
     -D prefix=/usr \
     -D vendorprefix=/usr \
     -D privlib=/usr/lib/perl5/5.40/core_perl \
     -D archlib=/usr/lib/perl5/5.40/core_perl \
     -D sitelib=/usr/lib/perl5/5.40/site_perl \
     -D sitearch=/usr/lib/perl5/5.40/site_perl \
     -D vendorlib=/usr/lib/perl5/5.40/vendor_perl \
     -D vendorarch=/usr/lib/perl5/5.40/vendor_perl \
     -D man1dir=/usr/share/man/man1 \
     -D man3dir=/usr/share/man/man3 \
     -D pager="/usr/bin/less -isR" \
     -D useshrplib \
     -D usethreads
  make
  make install
  unset BUILD_ZLIB BUILD_BZIP2
}

step_xml_parser() {
  prep xml-parser; tar -xf /sources/XML-Parser-2.47.tar.gz; cd XML-Parser-2.47 || exit 1
  perl Makefile.PL
  make; make install
}

step_intltool() {
  prep intltool; tar -xf /sources/intltool-0.51.0.tar.gz; cd intltool-0.51.0 || exit 1
  sed -i 's:\\\${:\\\$\\{:' intltool-update.in
  ./configure --prefix=/usr
  make; make install
  install -v -Dm644 doc/I18N-HOWTO /usr/share/doc/intltool-0.51.0/I18N-HOWTO
}

step_autoconf() {
  prep autoconf; tar -xf /sources/autoconf-2.72.tar.xz; cd autoconf-2.72 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_automake() {
  prep automake; tar -xf /sources/automake-1.17.tar.xz; cd automake-1.17 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.17
  make; make install
}

step_openssl() {
  prep openssl; tar -xf /sources/openssl-3.3.1.tar.gz; cd openssl-3.3.1 || exit 1
  ./config --prefix=/usr --openssldir=/etc/ssl --libdir=lib shared zlib-dynamic
  make
  sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
  make MANSUFFIX=ssl install
  mv -v /usr/share/doc/openssl /usr/share/doc/openssl-3.3.1
  cp -vfr doc/* /usr/share/doc/openssl-3.3.1
}

step_libelf() {
  prep elfutils; tar -xf /sources/elfutils-0.191.tar.bz2; cd elfutils-0.191 || exit 1
  ./configure --prefix=/usr --disable-debuginfod --enable-libdebuginfod=dummy
  make
  make -C libelf install
  install -vm644 config/libelf.pc /usr/lib/pkgconfig
  rm /usr/lib/libelf.a
}

step_libffi() {
  prep libffi; tar -xf /sources/libffi-3.4.6.tar.gz; cd libffi-3.4.6 || exit 1
  ./configure --prefix=/usr --disable-static --with-gcc-arch=native
  make; make install
}

step_python() {
  prep python; tar -xf /sources/Python-3.12.5.tar.xz
  cp -v /sources/python-3.12.5-docs-html.tar.bz2 .
  cd Python-3.12.5 || exit 1
  ./configure --prefix=/usr --enable-shared --with-system-expat --enable-optimizations
  make
  make install
  cat > /etc/pip.conf << 'EOF'
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
  install -v -dm755 /usr/share/doc/python-3.12.5/html
  tar --no-same-owner -xf ../python-3.12.5-docs-html.tar.bz2
  cp -R --no-preserve=mode python-3.12.5-docs-html/* /usr/share/doc/python-3.12.5/html
}

step_flit_core() {
  prep flit-core; tar -xf /sources/flit_core-3.9.0.tar.gz; cd flit_core-3.9.0 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --no-user --find-links dist flit_core
}

step_wheel() {
  prep wheel; tar -xf /sources/wheel-0.44.0.tar.gz; cd wheel-0.44.0 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --find-links=dist wheel
}

step_setuptools() {
  prep setuptools; tar -xf /sources/setuptools-72.2.0.tar.gz; cd setuptools-72.2.0 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --find-links dist setuptools
}

step_ninja() {
  prep ninja; tar -xf /sources/ninja-1.12.1.tar.gz; cd ninja-1.12.1 || exit 1
  export NINJAJOBS=4
  sed -i '/int Guess/a \
  int   j = 0;\
  char* jobs = getenv( "NINJAJOBS" );\
  if ( jobs != NULL ) j = atoi( jobs );\
  if ( j > 0 ) return j;\
' src/ninja.cc
  python3 configure.py --bootstrap
  install -vm755 ninja /usr/bin/
  install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
  install -vDm644 misc/zsh-completion /usr/share/zsh/site-functions/_ninja
}

step_meson() {
  prep meson; tar -xf /sources/meson-1.5.1.tar.gz; cd meson-1.5.1 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --find-links dist meson
  install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
  install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
}

step_coreutils() {
  prep coreutils; tar -xf /sources/coreutils-9.5.tar.xz; cd coreutils-9.5 || exit 1
  patch -Np1 -i /sources/coreutils-9.5-i18n-2.patch
  autoreconf -fiv
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr --enable-no-install-program=kill,uptime
  make
  make install
  mv -v /usr/bin/chroot /usr/sbin
  mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
}

step_check() {
  prep check; tar -xf /sources/check-0.15.2.tar.gz; cd check-0.15.2 || exit 1
  ./configure --prefix=/usr --disable-static
  make; make docdir=/usr/share/doc/check-0.15.2 install
}

step_diffutils() {
  prep diffutils; tar -xf /sources/diffutils-3.10.tar.xz; cd diffutils-3.10 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_gawk() {
  prep gawk; tar -xf /sources/gawk-5.3.0.tar.xz; cd gawk-5.3.0 || exit 1
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr
  make
  rm -f /usr/bin/gawk-5.3.0
  make install
  ln -sv gawk.1 /usr/share/man/man1/awk.1
  mkdir -pv /usr/share/doc/gawk-5.3.0
  cp -v doc/{awkforai.txt,*.{eps,pdf,jpg}} /usr/share/doc/gawk-5.3.0
}

step_findutils() {
  prep findutils; tar -xf /sources/findutils-4.10.0.tar.xz; cd findutils-4.10.0 || exit 1
  ./configure --prefix=/usr --localstatedir=/var/lib/locate
  make; make install
}

step_groff() {
  prep groff; tar -xf /sources/groff-1.23.0.tar.gz; cd groff-1.23.0 || exit 1
  PAGE=A4 ./configure --prefix=/usr
  make; make install
}

step_grub() {
  prep grub; tar -xf /sources/grub-2.12.tar.xz; cd grub-2.12 || exit 1
  unset CFLAGS CPPFLAGS CXXFLAGS LDFLAGS
  echo depends bli part_gpt > grub-core/extra_deps.lst
  ./configure --prefix=/usr --sysconfdir=/etc --disable-efiemu --disable-werror
  make; make install
  mkdir -p /usr/share/bash-completion/completions
  [ -f /etc/bash_completion.d/grub ] && mv -v /etc/bash_completion.d/grub /usr/share/bash-completion/completions/
}

step_gzip() {
  prep gzip; tar -xf /sources/gzip-1.13.tar.xz; cd gzip-1.13 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_iproute2() {
  prep iproute2; tar -xf /sources/iproute2-6.10.0.tar.xz; cd iproute2-6.10.0 || exit 1
  sed -i /ARPD/d Makefile
  rm -fv man/man8/arpd.8
  make NETNS_RUN_DIR=/run/netns
  make SBINDIR=/usr/sbin install
  mkdir -pv /usr/share/doc/iproute2-6.10.0
  cp -v COPYING README* /usr/share/doc/iproute2-6.10.0
}

step_kbd() {
  prep kbd; tar -xf /sources/kbd-2.6.4.tar.xz; cd kbd-2.6.4 || exit 1
  patch -Np1 -i /sources/kbd-2.6.4-backspace-1.patch
  sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
  sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
  ./configure --prefix=/usr --disable-vlock
  make; make install
  cp -R -v docs/doc -T /usr/share/doc/kbd-2.6.4
}

step_libpipeline() {
  prep libpipeline; tar -xf /sources/libpipeline-1.5.7.tar.gz; cd libpipeline-1.5.7 || exit 1
  ./configure --prefix=/usr
  make; make install
}

log "===== 第8章 批次C 开始 $(date) ====="
mkdir -p /build
run inetutils   step_inetutils
run less        step_less
run perl        step_perl
run xml-parser  step_xml_parser
run intltool    step_intltool
run autoconf    step_autoconf
run automake    step_automake
run openssl     step_openssl
run libelf      step_libelf
run libffi      step_libffi
run python      step_python
run flit-core   step_flit_core
run wheel       step_wheel
run setuptools  step_setuptools
run ninja       step_ninja
run meson       step_meson
run coreutils   step_coreutils
run check       step_check
run diffutils   step_diffutils
run gawk        step_gawk
run findutils   step_findutils
run groff       step_groff
run grub        step_grub
run gzip        step_gzip
run iproute2    step_iproute2
run kbd         step_kbd
run libpipeline step_libpipeline
rm -rf /build
log "===== 第8章 批次C 全部完成 $(date) ====="