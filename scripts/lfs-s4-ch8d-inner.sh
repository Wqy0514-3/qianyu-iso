#!/bin/bash
# qianyu LFS 阶段 4（第 8 章 批次 D，chroot 内执行）
# make, patch, tar, texinfo, vim, MarkupSafe, Jinja2, systemd, dbus, man-db,
# procps-ng, util-linux(终版), e2fsprogs + 配置 + 清理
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
    tail -15 "/tmp/ch8-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/$1"; mkdir -p "/build/$1"; cd "/build/$1" || exit 1; }

step_make() {
  prep make; tar -xf /sources/make-4.4.1.tar.gz; cd make-4.4.1 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_patch() {
  prep patch; tar -xf /sources/patch-2.7.6.tar.xz; cd patch-2.7.6 || exit 1
  ./configure --prefix=/usr
  make; make install
}

step_tar() {
  prep tar; tar -xf /sources/tar-1.35.tar.xz; cd tar-1.35 || exit 1
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr
  make; make install
  make -C doc install-html docdir=/usr/share/doc/tar-1.35
}

step_texinfo() {
  prep texinfo; tar -xf /sources/texinfo-7.1.tar.xz; cd texinfo-7.1 || exit 1
  ./configure --prefix=/usr
  make; make install
  make TEXMF=/usr/share/texmf install-tex
  pushd /usr/share/info >/dev/null
  rm -f dir
  for f in *; do install-info "$f" dir 2>/dev/null || true; done
  popd >/dev/null
}

step_vim() {
  prep vim; tar -xf /sources/vim-9.1.0660.tar.gz; cd vim-9.1.0660 || exit 1
  echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
  ./configure --prefix=/usr
  make; make install
  ln -sv vim /usr/bin/vi
  for L in /usr/share/man/{,*/}man1/vim.1; do
    ln -sv vim.1 "$(dirname "$L")/vi.1"
  done
  ln -sv ../vim/vim91/doc /usr/share/doc/vim-9.1.0660
  cat > /etc/vimrc << 'EOF'
" Begin /etc/vimrc
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1
set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif
" End /etc/vimrc
EOF
}

step_markupsafe() {
  prep markupsafe; tar -xf /sources/MarkupSafe-2.1.5.tar.gz; cd MarkupSafe-2.1.5 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --no-user --find-links dist Markupsafe
}

step_jinja2() {
  prep jinja2; tar -xf /sources/jinja2-3.1.4.tar.gz; cd jinja2-3.1.4 || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --no-user --find-links dist Jinja2
}

step_systemd() {
  prep systemd; tar -xf /sources/systemd-256.4.tar.gz; cd systemd-256.4 || exit 1
  sed -i -e 's/GROUP="render"/GROUP="video"/' \
         -e 's/GROUP="sgx", //' rules.d/50-udev-default.rules.in
  mkdir -p build; cd build || exit 1
  meson setup .. --prefix=/usr --buildtype=release -D default-dnssec=no \
        -D firstboot=false -D install-tests=false -D ldconfig=false \
        -D sysusers=false -D rpmmacrosdir=no -D homed=disabled -D userdb=false \
        -D man=disabled -D mode=release -D pamconfdir=no -D dev-kvm-mode=0660 \
        -D nobody-group=nogroup -D sysupdate=disabled -D ukify=disabled \
        -D docdir=/usr/share/doc/systemd-256.4
  ninja
  echo 'NAME="qianyu"' > /etc/os-release
  ninja install
  tar -xf /sources/systemd-man-pages-256.4.tar.xz --no-same-owner --strip-components=1 -C /usr/share/man
  systemd-machine-id-setup
  systemctl preset-all || true
}

step_dbus() {
  prep dbus; tar -xf /sources/dbus-1.14.10.tar.xz; cd dbus-1.14.10 || exit 1
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --runstatedir=/run \
              --enable-user-session --disable-static --disable-doxygen-docs \
              --disable-xml-docs --docdir=/usr/share/doc/dbus-1.14.10 \
              --with-system-socket=/run/dbus/system_bus_socket
  make; make install
  ln -sfv /etc/machine-id /var/lib/dbus
}

step_mandb() {
  prep man-db; tar -xf /sources/man-db-2.12.1.tar.xz; cd man-db-2.12.1 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/man-db-2.12.1 --sysconfdir=/etc \
              --disable-setuid --enable-cache-owner=bin \
              --with-browser=/usr/bin/lynx --with-vgrind=/usr/bin/vgrind \
              --with-grap=/usr/bin/grap
  make; make install
}

step_procps() {
  prep procps-ng; tar -xf /sources/procps-ng-4.0.4.tar.xz; cd procps-ng-4.0.4 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/procps-ng-4.0.4 \
              --disable-static --disable-kill --with-systemd
  make src_w_LDADD='$(LDADD) -lsystemd'
  make install
}

step_util_linux() {
  prep util-linux; tar -xf /sources/util-linux-2.40.2.tar.xz; cd util-linux-2.40.2 || exit 1
  ./configure --bindir=/usr/bin --libdir=/usr/lib --runstatedir=/run --sbindir=/usr/sbin \
              --disable-chfn-chsh --disable-login --disable-nologin --disable-su \
              --disable-setpriv --disable-runuser --disable-pylibmount \
              --disable-liblastlog2 --disable-static --without-python \
              ADJTIME_PATH=/var/lib/hwclock/adjtime \
              --docdir=/usr/share/doc/util-linux-2.40.2
  make; make install
}

step_e2fsprogs() {
  prep e2fsprogs; tar -xf /sources/e2fsprogs-1.47.1.tar.gz; cd e2fsprogs-1.47.1 || exit 1
  mkdir -v build; cd build || exit 1
  ../configure --prefix=/usr --sysconfdir=/etc --enable-elf-shlibs \
               --disable-libblkid --disable-libuuid --disable-uuidd --disable-fsck
  make
  make install
  rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
  [ -f /usr/share/info/libext2fs.info.gz ] && gunzip -v /usr/share/info/libext2fs.info.gz
  install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info 2>/dev/null || true
  makeinfo -o doc/com_err.info ../lib/et/com_err.texinfo
  install -v -m644 doc/com_err.info /usr/share/info
  install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info 2>/dev/null || true
  sed 's/metadata_csum_seed,//' -i /etc/mke2fs.conf
}

step_cleanup() {
  find /usr/lib /usr/libexec -name \*.la -delete
  find /usr -depth -name 'x86_64-lfs-linux-gnu*' -exec rm -rf {} + 2>/dev/null || true
  rm -rf /build
  echo "cleanup done"
}

log "===== 第8章 批次D 开始 $(date) ====="
mkdir -p /build
run make       step_make
run patch      step_patch
run tar        step_tar
run texinfo    step_texinfo
run vim        step_vim
run markupsafe step_markupsafe
run jinja2     step_jinja2
run systemd    step_systemd
run dbus       step_dbus
run man-db     step_mandb
run procps     step_procps
run util-linux step_util_linux
run e2fsprogs  step_e2fsprogs
run cleanup    step_cleanup
log "===== 第8章 批次D 全部完成 $(date) ====="