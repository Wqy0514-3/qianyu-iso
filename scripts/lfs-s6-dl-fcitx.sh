#!/bin/bash
# 下载 Debian bookworm 版 fcitx5 及依赖 deb 到 /root/qianyu-lfs/sources/s6/fcitx-debs
set -u
M=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6/fcitx-debs
mkdir -p "$D"; cd "$D" || exit 1
dl() {
  path="$1"; f="${path##*/}"; enc="${f//+/%2B}"
  if [ -s "$f" ]; then echo "HAVE $f"; return 0; fi
  curl -sS --max-time 180 -o "$f" "$M/$path" && echo "OK   $f $(stat -c%s "$f")" || echo "FAIL $f"
}
for p in \
  pool/main/f/fcitx5/fcitx5_5.0.21-3_amd64.deb \
  pool/main/f/fcitx5/fcitx5-data_5.0.21-3_all.deb \
  pool/main/f/fcitx5/fcitx5-modules_5.0.21-3_amd64.deb \
  pool/main/f/fcitx5/libfcitx5config6_5.0.21-3_amd64.deb \
  pool/main/f/fcitx5/libfcitx5core7_5.0.21-3_amd64.deb \
  pool/main/f/fcitx5/libfcitx5utils2_5.0.21-3_amd64.deb \
  pool/main/f/fcitx5-chinese-addons/fcitx5-chinese-addons_5.0.16-1_all.deb \
  pool/main/f/fcitx5-chinese-addons/fcitx5-chinese-addons-data_5.0.16-1_all.deb \
  pool/main/f/fcitx5-chinese-addons/fcitx5-pinyin_5.0.16-1_amd64.deb \
  pool/main/f/fcitx5-chinese-addons/fcitx5-module-punctuation_5.0.16-1_amd64.deb \
  pool/main/f/fcitx5-chinese-addons/fcitx5-module-fullwidth_5.0.16-1_amd64.deb \
  pool/main/f/fcitx5-gtk/fcitx5-frontend-gtk3_5.0.21-1_amd64.deb \
  pool/main/f/fcitx5-gtk/libfcitx5gclient2_5.0.21-1_amd64.deb \
  pool/main/libi/libime/libimecore0_1.0.16-1_amd64.deb \
  pool/main/libi/libime/libime-data_1.0.16-1_all.deb \
  pool/main/libi/libime/libime-data-language-model_1.0.16-1_amd64.deb \
  pool/main/libi/libime/libimepinyin0_1.0.16-1_amd64.deb \
  pool/main/libi/libime/libimetable0_1.0.16-1_amd64.deb \
  pool/main/o/opencc/libopencc1.1_1.1.6+ds1-1_amd64.deb \
  pool/main/o/opencc/libopencc-data_1.1.6+ds1-1_all.deb \
  pool/main/f/fmtlib/libfmt9_9.1.0+ds1-2_amd64.deb \
  pool/main/libu/libuv1/libuv1_1.44.2-1+deb12u1_amd64.deb \
  pool/main/x/xcb-util/libxcb-util1_0.4.0-1+b1_amd64.deb \
  pool/main/b/boost1.74/libboost-iostreams1.74.0_1.74.0-14.1_amd64.deb \
  pool/main/b/boost1.74/libboost-regex1.74.0_1.74.0-14.1_amd64.deb \
  pool/main/b/boost1.74/libboost-system1.74.0_1.74.0-14.1_amd64.deb \
  pool/main/b/boost1.74/libboost-filesystem1.74.0_1.74.0-14.1_amd64.deb \
  ; do dl "$p"; done
ls -la "$D" | wc -l