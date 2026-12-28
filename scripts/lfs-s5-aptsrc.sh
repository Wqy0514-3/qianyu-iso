#!/bin/bash
# 用 apt 源码仓库补齐 freedesktop 系缺失源码（deb.debian.org + deb-src）
set -u
OUT=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-aptsrc.log
mkdir -p "$OUT" "$(dirname "$LOG")"
: > "$LOG"
exec >> "$LOG" 2>&1

cp -a /etc/apt/sources.list /etc/apt/sources.list.bak-qianyu 2>/dev/null || true
cat > /etc/apt/sources.list << "EOF"
deb https://deb.debian.org/debian/ trixie main contrib non-free non-free-firmware
deb-src https://deb.debian.org/debian/ trixie main contrib
EOF
rm -f /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
echo "== apt-get update $(date +%T)"
apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=25 update
echo "== update rc=$?"

mkdir -p /root/qianyu-lfs/aptsrc && cd /root/qianyu-lfs/aptsrc || exit 1
for p in fontconfig libdrm libxkbcommon libevdev libinput libdisplay-info wayland wayland-protocols seatd wlroots mesa; do
  echo "== apt-get source $p $(date +%T)"
  apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=25 source --download-only "$p"
  echo "   rc=$?"
done
echo "== 文件："
ls -l /root/qianyu-lfs/aptsrc | head -40