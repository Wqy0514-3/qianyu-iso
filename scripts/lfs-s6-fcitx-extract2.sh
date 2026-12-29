#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6/fcitx-debs
cd "$D" || exit 1
get() { # $1 pool path, $2 filename
  [ -s "$2" ] || curl -sS --max-time 120 -o "$2" "$M/$1${2//+/%2B}" || { echo "FAIL $2"; return 1; }
  echo "OK $2 $(stat -c%s "$2")"
  dpkg-deb -x "$2" /root/qianyu-lfs/lfs || echo "EXTRACT FAIL $2"
}
get pool/main/libx/libxkbfile/ libxkbfile1_1.1.0-1_amd64.deb
get pool/main/libx/libxkbcommon/ libxkbcommon-x11-0_1.5.0-1_amd64.deb
get pool/main/e/enchant-2/ libenchant-2-2_2.3.3-2_amd64.deb
get pool/main/m/marisa/ libmarisa0_0.2.6-13+b1_amd64.deb
get pool/main/x/xcb-util-wm/ libxcb-ewmh2_0.4.1-1.1_amd64.deb
get pool/main/x/xcb-util-wm/ libxcb-icccm4_0.4.1-1.1_amd64.deb
get pool/main/x/xcb-util-keysyms/ libxcb-keysyms1_0.4.1-1_amd64.deb
get pool/main/x/xcb-imdkit/ libxcb-imdkit1_1.0.4-3_amd64.deb