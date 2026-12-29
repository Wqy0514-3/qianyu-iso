#!/bin/bash
# 在 LFS chroot 内编译 Waydroid 依赖栈（第一批：C 库与 LXC）
exec > /tmp/s4-inner.log 2>&1
set -o pipefail
S=/sources/s6/waydroid/dl
W=/tmp/wdbuild
mkdir -p "$W" /var/log/qianyu
LOG=/tmp/ch8-wd1.log
: > "$LOG"
say(){ echo "[$(date +%T)] $*" | tee -a "$LOG"; }

build_seccomp() {
  [ -f /usr/lib/pkgconfig/libseccomp.pc ] && { say "libseccomp 已存在"; return; }
  say "== libseccomp 2.6.2"
  rm -rf "$W/libseccomp"; mkdir -p "$W/libseccomp"
  tar -xzf "$S/libseccomp-2.6.2.tar.gz" -C "$W/libseccomp" --strip-components=1
  cd "$W/libseccomp"
  ./configure --prefix=/usr --disable-static >>"$LOG" 2>&1 || return 1
  make -j6 >>"$LOG" 2>&1 || return 1
  make install >>"$LOG" 2>&1 || return 1
  ldconfig
  touch /tmp/ch8-wd-seccomp.done
}

build_iptables() {
  [ -x /usr/sbin/iptables-legacy ] && { say "iptables 已存在"; return; }
  say "== iptables 1.8.11 (legacy)"
  rm -rf "$W/iptables"; mkdir -p "$W/iptables"
  tar -xJf "$S/iptables-1.8.11.tar.xz" -C "$W/iptables" --strip-components=1
  cd "$W/iptables"
  ./configure --prefix=/usr --sbindir=/usr/sbin --disable-nftables --disable-connlabel --disable-nfsynproxy --disable-bpf-compiler --disable-static >>"$LOG" 2>&1 || return 1
  make -j6 >>"$LOG" 2>&1 || return 1
  make install >>"$LOG" 2>&1 || return 1
  ldconfig
  touch /tmp/ch8-wd-iptables.done
}

build_lxc() {
  [ -x /usr/bin/lxc-start ] && { say "lxc 已存在"; return; }
  say "== lxc 6.0.6 (meson)"
  rm -rf "$W/lxc"; mkdir -p "$W/lxc"
  tar -xzf "$S/lxc-6.0.6.tar.gz" -C "$W/lxc" --strip-components=1
  cd "$W/lxc"
  meson setup build --prefix=/usr --sysconfdir=/etc --localstatedir=/var \
    -Dman=false -Dexamples=false -Dtests=false -Dapparmor=false -Dselinux=false \
    -Dopenssl=false -Ddbus=false -Dpam-cgroup=false -Dinstall-init-files=false \
    -Dseccomp=true -Dcapabilities=true -Dtools=true -Dcommands=true -Dtools-multicall=false \
    -Ddoc-path=/usr/share/doc/lxc -Ddata-path=lib/lxc -Drootfs-mount-path=lxc/rootfs \
    >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ninja -C build >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ninja -C build install >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ldconfig
  touch /tmp/ch8-wd-lxc.done
}

build_glibutil() {
  [ -f /usr/lib/pkgconfig/libglibutil.pc ] && { say "libglibutil 已存在"; return; }
  say "== libglibutil 1.0.83"
  rm -rf "$W/libglibutil"; mkdir -p "$W/libglibutil"
  tar -xzf "$S/libglibutil-src.tar.gz" -C "$W/libglibutil" --strip-components=1
  cd "$W/libglibutil"
  make -j6 >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  make PREFIX=/usr install-dev >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ldconfig
  touch /tmp/ch8-wd-glibutil.done
}

build_gbinder() {
  [ -f /usr/lib/pkgconfig/libgbinder.pc ] && { say "libgbinder 已存在"; return; }
  say "== libgbinder 1.1.57"
  rm -rf "$W/libgbinder"; mkdir -p "$W/libgbinder"
  tar -xzf "$S/libgbinder-src.tar.gz" -C "$W/libgbinder" --strip-components=1
  cd "$W/libgbinder"
  make -j6 >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  make PREFIX=/usr install-dev >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ldconfig
  touch /tmp/ch8-wd-gbinder.done
}

build_radio() {
  [ -f /usr/lib/pkgconfig/libgbinder-radio.pc ] && { say "libgbinder-radio 已存在"; return; }
  say "== libgbinder-radio 1.6.7"
  rm -rf "$W/libgbinder-radio"; mkdir -p "$W/libgbinder-radio"
  tar -xzf "$S/libgbinder-radio-src.tar.gz" -C "$W/libgbinder-radio" --strip-components=1
  cd "$W/libgbinder-radio"
  make -j6 >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  make PREFIX=/usr install-dev >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ldconfig
  touch /tmp/ch8-wd-radio.done
}

rc=0
for f in build_seccomp build_iptables build_glibutil build_gbinder build_radio build_lxc; do
  say ">> $f"
  $f || { say "FAIL $f rc=$?"; rc=1; break; }
  say "<< $f OK"
done
say "WD-BATCH1 rc=$rc"
tail -8 "$LOG" | tee -a /tmp/s4-inner.log
exit $rc