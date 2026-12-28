#!/bin/bash
# 在 chroot 内部（$LFS 根）执行：LFS 12.2 systemd 第 7 章
# 7.6 基本文件、gettext、bison、perl、Python、texinfo、util-linux、清理
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
LOG=/tmp/s3-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }
done_() { [ -f "/tmp/ch7-$1.done" ]; }
mark()  { touch "/tmp/ch7-$1.done"; }
run() {
  name="$1"; shift
  if done_ "$name"; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch7-$name.log" 2>&1; then
    mark "$name"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -8 "/tmp/ch7-$name.log" >> "$LOG"
    exit 1
  fi
}

step_files() {
  ln -sv /proc/self/mounts /etc/mtab
  cat > /etc/hosts << 'EOF'
127.0.0.1  localhost qianyu
::1        localhost
EOF
  cat > /etc/passwd << 'EOF'
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
EOF
  cat > /etc/group << 'EOF'
root:x:0:
bin:x:1:daemon
sys:x:2:
kmem:x:3:
tape:x:4:
tty:x:5:
daemon:x:6:
floppy:x:7:
disk:x:8:
lp:x:9:
dialout:x:10:
audio:x:11:
video:x:12:
utmp:x:13:
cdrom:x:15:
adm:x:16:
messagebus:x:18:
systemd-journal:x:23:
input:x:24:
mail:x:34:
kvm:x:61:
systemd-journal-gateway:x:73:
systemd-journal-remote:x:74:
systemd-journal-upload:x:75:
systemd-network:x:76:
systemd-resolve:x:77:
systemd-timesync:x:78:
systemd-coredump:x:79:
uuidd:x:80:
systemd-oom:x:81:
wheel:x:97:
users:x:999:
nogroup:x:65534:
EOF
  localedef -i C -f UTF-8 C.UTF-8
  mkdir -pv /var/log
  touch /var/log/{btmp,lastlog,faillog,wtmp}
  chgrp -v utmp /var/log/lastlog
  chmod -v 664 /var/log/lastlog
  chmod -v 600 /var/log/btmp
}

step_gettext() {
  rm -rf /build/gettext; mkdir -p /build/gettext; cd /build/gettext || exit 1
  tar -xf /sources/gettext-0.22.5.tar.xz; cd gettext-0.22.5 || exit 1
  ./configure --disable-shared
  make
  cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin
}

step_bison() {
  rm -rf /build/bison; mkdir -p /build/bison; cd /build/bison || exit 1
  tar -xf /sources/bison-3.8.2.tar.xz; cd bison-3.8.2 || exit 1
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make
  make install
}

step_perl() {
  rm -rf /build/perl; mkdir -p /build/perl; cd /build/perl || exit 1
  tar -xf /sources/perl-5.40.0.tar.xz; cd perl-5.40.0 || exit 1
  sh Configure -des \
     -D prefix=/usr \
     -D vendorprefix=/usr \
     -D useshrplib \
     -D privlib=/usr/lib/perl5/5.40/core_perl \
     -D archlib=/usr/lib/perl5/5.40/core_perl \
     -D sitelib=/usr/lib/perl5/5.40/site_perl \
     -D sitearch=/usr/lib/perl5/5.40/site_perl \
     -D vendorlib=/usr/lib/perl5/5.40/vendor_perl \
     -D vendorarch=/usr/lib/perl5/5.40/vendor_perl
  make
  make install
}

step_python() {
  rm -rf /build/python; mkdir -p /build/python; cd /build/python || exit 1
  tar -xf /sources/Python-3.12.5.tar.xz; cd Python-3.12.5 || exit 1
  ./configure --prefix=/usr --enable-shared --without-ensurepip
  make
  make install
}

step_texinfo() {
  rm -rf /build/texinfo; mkdir -p /build/texinfo; cd /build/texinfo || exit 1
  tar -xf /sources/texinfo-7.1.tar.xz; cd texinfo-7.1 || exit 1
  ./configure --prefix=/usr
  make
  make install
}

step_util_linux() {
  mkdir -pv /var/lib/hwclock
  rm -rf /build/util-linux; mkdir -p /build/util-linux; cd /build/util-linux || exit 1
  tar -xf /sources/util-linux-2.40.2.tar.xz; cd util-linux-2.40.2 || exit 1
  ./configure --libdir=/usr/lib \
      --runstatedir=/run \
      --disable-chfn-chsh \
      --disable-login \
      --disable-nologin \
      --disable-su \
      --disable-setpriv \
      --disable-runuser \
      --disable-pylibmount \
      --disable-static \
      --disable-liblastlog2 \
      --without-python \
      ADJTIME_PATH=/var/lib/hwclock/adjtime \
      --docdir=/usr/share/doc/util-linux-2.40.2
  make
  make install
}

step_clean() {
  rm -rf /usr/share/{info,man,doc}/*
  find /usr/{lib,libexec} -name \*.la -delete
  rm -rf /tools
  rm -rf /build
  echo "clean done"
}

log "===== 第7章 chroot 开始 $(date) ====="
run files     step_files
run gettext   step_gettext
run bison     step_bison
run perl      step_perl
run python    step_python
run texinfo   step_texinfo
run util-linux step_util_linux
run clean     step_clean
log "===== 第7章 chroot 全部完成 $(date) ====="