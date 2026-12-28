#!/bin/bash
# qianyu 阶段 5 第一批源码下载（基础图形/字体/Wayland 层）
# 源码统一放到 /root/qianyu-lfs/sources/s5/
SRC=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl1.log
mkdir -p "$SRC" "$(dirname "$LOG")"
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

fetch() {
  local name="$1"; shift
  local out="$SRC/$name"
  if [ -s "$out" ] && tar -tf "$out" >/dev/null 2>&1; then log "SKIP  $name (存在且可读)"; return 0; fi
  rm -f "$out" "$out.part"
  local url
  for url in "$@"; do
    log "GET   $name <- $url"
    if curl -fL --retry 2 --retry-delay 2 --connect-timeout 20 -m 900 -o "$out.part" "$url" >> "$LOG" 2>&1; then
      if tar -tf "$out.part" >/dev/null 2>&1; then mv -f "$out.part" "$out"; log "OK    $name ($(stat -c %s "$out") bytes)"; return 0; fi
      log "BAD   $name (tar 校验失败)"
    else
      log "FAIL  $name <- $url"
    fi
    rm -f "$out.part"
  done
  log "MISS  $name 全部地址失败"
  return 1
}

fails=0
fetch libpng-1.6.44.tar.xz \
  https://download.sourceforge.net/libpng/libpng-1.6.44.tar.xz \
  https://downloads.sourceforge.net/project/libpng/libpng16/1.6.44/libpng-1.6.44.tar.xz || fails=$((fails+1))
fetch freetype-2.13.3.tar.xz \
  https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz \
  https://downloads.sourceforge.net/project/freetype/freetype2/2.13.3/freetype-2.13.3.tar.xz || fails=$((fails+1))
fetch harfbuzz-9.0.0.tar.xz \
  https://github.com/harfbuzz/harfbuzz/releases/download/9.0.0/harfbuzz-9.0.0.tar.xz \
  https://mirrors.kernel.org/gentoo/distfiles/harfbuzz-9.0.0.tar.xz || fails=$((fails+1))
fetch fontconfig-2.15.0.tar.xz \
  https://www.freedesktop.org/software/fontconfig/release/fontconfig-2.15.0.tar.xz \
  https://dri.freedesktop.org/fontconfig/fontconfig-2.15.0.tar.xz || fails=$((fails+1))
fetch pixman-0.43.4.tar.gz \
  https://www.cairographics.org/releases/pixman-0.43.4.tar.gz \
  https://dri.freedesktop.org/pixman/pixman-0.43.4.tar.gz || fails=$((fails+1))
fetch libdrm-2.4.123.tar.xz \
  https://dri.freedesktop.org/libdrm/libdrm-2.4.123.tar.xz \
  https://www.freedesktop.org/software/libdrm/libdrm-2.4.123.tar.xz || fails=$((fails+1))
fetch libxml2-2.13.3.tar.xz \
  https://download.gnome.org/sources/libxml2/2.13/libxml2-2.13.3.tar.xz \
  https://mirrors.kernel.org/gentoo/distfiles/libxml2-2.13.3.tar.xz || fails=$((fails+1))
fetch libxkbcommon-1.7.0.tar.xz \
  https://xkbcommon.org/download/libxkbcommon-1.7.0.tar.xz \
  https://dri.freedesktop.org/xorg/lib/libxkbcommon-1.7.0.tar.xz || fails=$((fails+1))
fetch xkeyboard-config-2.42.tar.xz \
  https://xorg.freedesktop.org/archive/individual/data/xkeyboard-config/xkeyboard-config-2.42.tar.xz \
  https://www.x.org/releases/individual/data/xkeyboard-config/xkeyboard-config-2.42.tar.xz || fails=$((fails+1))
fetch libevdev-1.13.2.tar.xz \
  https://www.freedesktop.org/software/libevdev/libevdev-1.13.2.tar.xz \
  https://dri.freedesktop.org/libevdev/libevdev-1.13.2.tar.xz || fails=$((fails+1))
fetch libinput-1.26.2.tar.gz \
  https://gitlab.freedesktop.org/libinput/libinput/-/archive/1.26.2/libinput-1.26.2.tar.gz \
  https://www.freedesktop.org/software/libinput/libinput-1.26.2.tar.gz || fails=$((fails+1))
fetch wayland-1.23.1.tar.xz \
  https://gitlab.freedesktop.org/wayland/wayland/-/releases/1.23.1/downloads/wayland-1.23.1.tar.xz \
  https://wayland.freedesktop.org/releases/wayland-1.23.1.tar.xz || fails=$((fails+1))
fetch wayland-protocols-1.36.tar.xz \
  https://gitlab.freedesktop.org/wayland/wayland-protocols/-/releases/1.36/downloads/wayland-protocols-1.36.tar.xz \
  https://wayland.freedesktop.org/releases/wayland-protocols-1.36.tar.xz || fails=$((fails+1))
fetch libdisplay-info-0.2.0.tar.xz \
  https://gitlab.freedesktop.org/emersion/libdisplay-info/-/releases/0.2.0/downloads/libdisplay-info-0.2.0.tar.xz || fails=$((fails+1))
fetch seatd-0.8.0.tar.gz \
  https://gitlab.freedesktop.org/wlroots/seatd/-/archive/0.8.0/seatd-0.8.0.tar.gz \
  https://git.sr.ht/~kennylevinsen/seatd/archive/0.8.0.tar.gz || fails=$((fails+1))
fetch wlroots-0.18.1.tar.bz2 \
  https://gitlab.freedesktop.org/wlroots/wlroots/-/releases/0.18.1/downloads/wlroots-0.18.1.tar.bz2 || fails=$((fails+1))
fetch mesa-24.2.4.tar.xz \
  https://archive.mesa3d.org/mesa-24.2.4.tar.xz \
  https://mesa.freedesktop.org/archive/mesa-24.2.4.tar.xz || fails=$((fails+1))
log "下载完成：失败 $fails 项；目录 $SRC"
ls -l "$SRC" | tee -a "$LOG"