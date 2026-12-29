#!/bin/bash
# 探测 Debian bookworm TUNA 镜像上输入法相关包
M=https://mirrors.tuna.tsinghua.edu.cn/debian
for d in \
  "$M/pool/main/f/fcitx5/" \
  "$M/pool/main/f/fcitx5-chinese-addons/" \
  "$M/pool/main/f/fcitx5-gtk/" \
  "$M/pool/main/libi/libime/" \
  "$M/pool/main/o/opencc/" \
  "$M/pool/main/f/fmtlib/" \
  "$M/pool/main/libu/libuv1/" \
  "$M/pool/main/libx/libxcb-imdkit/" \
  "$M/pool/main/x/xcb-util/" \
  "$M/pool/main/libx/libxkbfile/" \
  "$M/pool/main/libx/libxkbcommon/" \
  "$M/pool/main/e/enchant-2/" \
  "$M/pool/main/b/boost1.74/" ; do
  echo "== $d"
  curl -s --max-time 30 "$d" | grep -oE 'href="[^"]+\.deb"' | sed 's/href="//;s/"//' | grep -E 'amd64|all' | sort -u | tail -30
done