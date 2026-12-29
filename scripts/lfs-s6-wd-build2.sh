#!/bin/bash
# 在 LFS chroot 内编译/安装 Waydroid 依赖栈（第二批：dnsmasq、Cython、gbinder-python、dbus-python、waydroid）
exec > /tmp/s4-inner.log 2>&1
set -o pipefail
S=/sources/s6/waydroid/dl
W=/tmp/wdbuild2
mkdir -p "$W" /var/log/qianyu
LOG=/tmp/ch8-wd2.log
: > "$LOG"
say(){ echo "[$(date +%T)] $*" | tee -a "$LOG"; }

build_dnsmasq() {
  [ -x /usr/sbin/dnsmasq ] && { say "dnsmasq 已存在"; return; }
  say "== dnsmasq 2.90"
  rm -rf "$W/dnsmasq"; mkdir -p "$W/dnsmasq"
  tar -xzf "$S/dnsmasq-2.90.tar.gz" -C "$W/dnsmasq" --strip-components=1
  cd "$W/dnsmasq"
  make -j6 PREFIX=/usr >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  make install PREFIX=/usr >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  touch /tmp/ch8-wd-dnsmasq.done
}

build_cython() {
  python3 -c 'import Cython' 2>/dev/null && { say "Cython 已存在"; return; }
  say "== Cython 3.0.11"
  rm -rf "$W/Cython"; mkdir -p "$W/Cython"
  tar -xzf "$S/Cython-3.0.11.tar.gz" -C "$W/Cython" --strip-components=1
  cd "$W/Cython"
  python3 -m pip install --no-build-isolation --no-deps --break-system-packages . >>"$LOG" 2>&1 || { tail -30 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  python3 -c 'import Cython; print("Cython", Cython.__version__)' >>"$LOG" 2>&1 || return 1
  touch /tmp/ch8-wd-cython.done
}

build_gbp() {
  python3 -c 'import gbinder' 2>/dev/null && { say "gbinder-python 已存在"; return; }
  say "== gbinder-python 1.3.1"
  rm -rf "$W/gbp"; mkdir -p "$W/gbp"
  cp -a "$S/gbinder-python/." "$W/gbp/"
  cd "$W/gbp"
  python3 setup.py build_ext >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  python3 setup.py install >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  python3 -c 'import gbinder; print("gbinder OK")' >>"$LOG" 2>&1 || return 1
  touch /tmp/ch8-wd-gbp.done
}

build_dbuspy() {
  python3 -c 'import dbus' 2>/dev/null && { say "dbus-python 已存在"; return; }
  say "== dbus-python 1.5.1"
  rm -rf "$W/dbuspy"; mkdir -p "$W/dbuspy"
  tar -xzf "$S/dbus-python-1.5.1.tar.gz" -C "$W/dbuspy" --strip-components=1
  cd "$W/dbuspy"
  meson setup build --prefix=/usr -Dtests=false -Ddoc=false >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ninja -C build >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ninja -C build install >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  ldconfig
  python3 -c 'import dbus; print("dbus-python", dbus.__version__)' >>"$LOG" 2>&1 || return 1
  touch /tmp/ch8-wd-dbuspy.done
}

install_waydroid() {
  [ -f /usr/lib/waydroid/waydroid.py ] && { say "waydroid 已存在"; return; }
  say "== waydroid 1.6.3"
  rm -rf "$W/waydroid"; mkdir -p "$W/waydroid"
  tar -xzf "$S/waydroid-src.tar.gz" -C "$W/waydroid" --strip-components=1
  cd "$W/waydroid"
  make install >>"$LOG" 2>&1 || { tail -40 "$LOG" | tee -a /tmp/s4-inner.log; return 1; }
  # 去掉会显示英文的桌面菜单/图标文件（qianyu 桌面不使用 XDG 菜单，避免出现英文 Waydroid 条目）
  rm -f /usr/share/applications/Waydroid.desktop /usr/share/applications/waydroid.market.desktop /usr/share/applications/waydroid.app.install.desktop
  rm -f /etc/xdg/menus/applications-merged/waydroid.menu /usr/share/desktop-directories/waydroid.directory
  # 内核未启用 xt_CHECKSUM，去掉 mangle CHECKSUM 规则（仅影响 DHCP 校验和填充，不影响联网）
  sed -i '/CHECKSUM --checksum-fill/d' /usr/lib/waydroid/data/scripts/waydroid-net.sh
  touch /tmp/ch8-wd-waydroid.done
}

rc=0
for f in build_dnsmasq build_cython build_gbp build_dbuspy install_waydroid; do
  say ">> $f"
  $f || { say "FAIL $f rc=$?"; rc=1; break; }
  say "<< $f OK"
done
say "WD-BATCH2 rc=$rc"
tail -8 "$LOG" | tee -a /tmp/s4-inner.log
exit $rc