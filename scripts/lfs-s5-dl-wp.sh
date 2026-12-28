#!/bin/bash
DST=/root/qianyu-lfs/sources/s5
dl() {
  local dir="$1" pat="$2" out="$3"
  local B="https://deb.debian.org/debian/pool/main/$dir"
  local html f
  for i in 1 2 3 4; do
    html=$(curl -sL --connect-timeout 15 -m 45 "$B/" 2>/dev/null)
    f=$(printf '%s\n' "$html" | grep -oE "$pat" | sort -uV | tail -1)
    [ -n "$f" ] && break; sleep 2
  done
  echo "pick[$out]: $f"
  [ -z "$f" ] && return 1
  for i in 1 2 3 4; do
    if curl -fL --connect-timeout 20 -m 600 -o "$DST/$out" "$B/$f" ${4:-} 2>/dev/null && tar -tf "$DST/$out" >/dev/null 2>&1; then
      echo "OK $(stat -c %s "$DST/$out")"; tar -tf "$DST/$out" | head -1; return 0
    fi
    rm -f "$DST/$out"; sleep 2
  done
  return 1
}
dl w/wayland-protocols 'wayland-protocols_[0-9.]+\.tar\.xz' wayland-protocols-new.tar.xz