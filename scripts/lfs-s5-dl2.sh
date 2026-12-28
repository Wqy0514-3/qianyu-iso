#!/bin/bash
# qianyu 阶段5 第二批下载：从 deb.debian.org 源码池补齐 freedesktop 系源码
DST=/root/qianyu-lfs/sources/s5
TMP=/root/qianyu-lfs/aptsrc
LOG=/root/qianyu-lfs/logs/s5-dl2.log
mkdir -p "$DST" "$TMP" "$(dirname "$LOG")"
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

get_listing() { # dir -> 输出 orig 文件名列表
  local dir="$1" i html
  for i in 1 2 3 4 5; do
    html=$(curl -sL --connect-timeout 15 -m 40 "https://deb.debian.org/debian/pool/main/$dir/" 2>/dev/null)
    if [ -n "$html" ]; then printf '%s\n' "$html" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sed 's/href="//; s/"$//' | sort -u; return 0; fi
    sleep 2
  done
  return 1
}
grab() { # 包名 目录 匹配正则 目标文件名
  local pkg="$1" dir="$2" pat="$3" target="$4"
  if [ -s "$DST/$target" ] && tar -tf "$DST/$target" >/dev/null 2>&1; then log "SKIP  $target"; return 0; fi
  local f url i ok
  f=$(get_listing "$dir" | grep -E "$pat" | sort -V | tail -1)
  if [ -z "$f" ]; then log "NOLIST $pkg (.$dir)"; return 1; fi
  log "PICK  $pkg -> $f"
  for url in "https://deb.debian.org/debian/pool/main/$dir/$f" "https://mirrors.kernel.org/debian/pool/main/$dir/$f"; do
    for i in 1 2 3; do
      if curl -fL --connect-timeout 20 -m 600 -o "$TMP/$target.part" "$url" 2>/dev/null && tar -tf "$TMP/$target.part" >/dev/null 2>&1; then
        mv -f "$TMP/$target.part" "$DST/$target"; log "OK    $target ($(stat -c %s "$DST/$target") bytes)"; return 0
      fi
      rm -f "$TMP/$target.part"; sleep 2
    done
  done
  log "FAIL  $pkg"
  return 1
}
f=0
grab fontconfig        f/fontconfig       'fontconfig_2\.15\.0'            fontconfig-2.15.0.tar.xz || f=$((f+1))
grab libdrm            libd/libdrm        'libdrm_2\.4\.12[0-9]'           libdrm-2.4.123.tar.xz || f=$((f+1))
grab libxkbcommon      libx/libxkbcommon  'libxkbcommon_1\.[78]'           libxkbcommon-1.7.0.tar.xz || f=$((f+1))
grab libevdev          libe/libevdev      'libevdev_1\.13\.2'              libevdev-1.13.2.tar.xz || f=$((f+1))
grab libinput          libi/libinput      'libinput_1\.2[5-9]'             libinput-1.26.2.tar.gz || f=$((f+1))
grab libdisplay-info   libd/libdisplay-info 'libdisplay-info_0\.2'         libdisplay-info-0.2.0.tar.xz || f=$((f+1))
grab wayland           w/wayland          'wayland_1\.2[23]'               wayland-1.23.1.tar.xz || f=$((f+1))
grab wayland-protocols w/wayland-protocols 'wayland-protocols_1\.3[6-9]'   wayland-protocols-1.36.tar.xz || f=$((f+1))
grab seatd             s/seatd            'seatd_0\.8'                     seatd-0.8.0.tar.gz || f=$((f+1))
grab wlroots           w/wlroots          'wlroots_0\.18\.1'               wlroots-0.18.1.tar.bz2 || f=$((f+1))
grab mesa              m/mesa             'mesa_2[45]\.[0-9]+\.[0-9]+'    mesa-24.2.4.tar.xz || f=$((f+1))
log "dl2 完成，失败 $f 项"
ls -l "$DST" | tee -a "$LOG"