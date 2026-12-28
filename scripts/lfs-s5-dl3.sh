#!/bin/bash
# qianyu 阶段5：补齐 libevdev / seatd / wlroots
DST=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl3.log
mkdir -p "$DST" "$(dirname "$LOG")"
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }
get() { # 目标名 url...
  local target="$1"; shift
  if [ -s "$DST/$target" ] && tar -tf "$DST/$target" >/dev/null 2>&1; then log "SKIP  $target"; return 0; fi
  local url i
  for url in "$@"; do
    for i in 1 2 3; do
      if curl -fL --connect-timeout 20 -m 300 -o "$DST/$target.part" "$url" 2>/dev/null && tar -tf "$DST/$target.part" >/dev/null 2>&1; then
        mv -f "$DST/$target.part" "$DST/$target"; log "OK    $target ($(stat -c %s "$DST/$target")) <- $url"; return 0
      fi
      rm -f "$DST/$target.part"; sleep 2
    done
  done
  log "FAIL  $target"; return 1
}
get libevdev-1.13.2.tar.gz \
  https://github.com/whot/libevdev/archive/refs/tags/libevdev-1.13.2.tar.gz \
  https://github.com/whot/libevdev/archive/refs/tags/1.13.2.tar.gz
get seatd-0.8.0.tar.gz \
  https://github.com/kennylevinsen/seatd/archive/refs/tags/0.8.0.tar.gz \
  https://github.com/kennylevinsen/seatd/archive/refs/tags/v0.8.0.tar.gz
get wlroots-0.18.1.tar.bz2 \
  https://github.com/swaywm/wlroots/archive/refs/tags/0.18.1.tar.gz \
  https://github.com/swaywm/wlroots/archive/refs/tags/0.18.0.tar.gz \
  https://github.com/swaywm/wlroots/archive/refs/tags/0.17.1.tar.gz
# 若 GitHub 没有 0.18.1，再从 debian pool 目录列表中找
if [ ! -s "$DST/wlroots-0.18.1.tar.bz2" ]; then
  html=$(curl -sL --connect-timeout 15 -m 40 "https://deb.debian.org/debian/pool/main/w/wlroots/")
  echo "$html" | grep -oE 'href="[^"]+\.orig\.tar\.(xz|gz|bz2)"' | sort -u | tee -a "$LOG"
  f=$(echo "$html" | grep -oE 'wlroots_[0-9.]+\.orig\.tar\.(xz|gz|bz2)' | sort -uV | tail -1)
  [ -n "$f" ] && get wlroots-0.18.1.tar.bz2 "https://deb.debian.org/debian/pool/main/w/wlroots/$f"
fi
log "dl3 结束"
ls -l "$DST" | tee -a "$LOG"