#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl4.log
mkdir -p "$DST"; : > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }
B=https://deb.debian.org/debian/pool/main
grabdir() { # 目录 正则 目标文件名
  local dir="$1" pat="$2" target="$3" html f url i
  if [ -s "$DST/$target" ] && tar -tf "$DST/$target" >/dev/null 2>&1; then log "SKIP $target"; return 0; fi
  for i in 1 2 3 4; do
    html=$(curl -sL --connect-timeout 15 -m 45 "$B/$dir/" 2>/dev/null)
    f=$(printf '%s\n' "$html" | grep -oE '[A-Za-z0-9._+~-]+\.orig\.tar\.(xz|gz|bz2)' | grep -E "$pat" | sort -uV | tail -1)
    [ -n "$f" ] && break; sleep 2
  done
  if [ -z "$f" ]; then log "NOLIST $dir"; printf '%s\n' "$html" | grep -oE 'href="[^"]+"' | head -20 >> "$LOG"; return 1; fi
  log "PICK  $dir -> $f"
  for i in 1 2 3 4; do
    if curl -fL --connect-timeout 20 -m 300 -o "$DST/$target.part" "$B/$dir/$f" 2>/dev/null && tar -tf "$DST/$target.part" >/dev/null 2>&1; then
      mv -f "$DST/$target.part" "$DST/$target"; log "OK    $target ($(stat -c %s "$DST/$target"))"; return 0; fi
    rm -f "$DST/$target.part"; sleep 2
  done
  log "FAIL  $target"; return 1
}
grabdir libe/libevdev '^libevdev_1\.13' libevdev-1.13.2.tar.xz
grabdir w/wlroots '^wlroots_0\.18' wlroots-0.18.1.tar.bz2
ls -l "$DST" | tee -a "$LOG"