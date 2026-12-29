#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
for d in pool/main/m/marisa/ pool/main/x/xcb-util-wm/ pool/main/x/xcb-util-keysyms/ pool/main/libx/libxcb-imdkit/ pool/main/e/enchant-2/; do
  echo "== $d"
  curl -s --max-time 30 "$M/$d" | grep -oE 'href="[^"]+amd64\.deb"' | sed 's/href="//;s/"//' | grep -E '^lib(marisa|xcb-ewmh|xcb-icccm|xcb-keysyms|xcb-imdkit|enchant)' | sort -u
done