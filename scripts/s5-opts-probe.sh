#!/bin/bash
# 打印各源码包 meson_options.txt/meson.options 的选项名（只读探测）
S=/root/qianyu-lfs/sources/s5
mkdir -p /tmp/optprobe && cd /tmp/optprobe || exit 1
for f in glib.tar.xz pcre2.tar.bz2 cairo.tar.xz fribidi.tar.xz pango.tar.xz labwc.tar.gz; do
  [ -f "$S/$f" ] || { echo "## $f MISSING"; continue; }
  echo "## $f"
  tar -tf "$S/$f" | awk -F/ '{print $1}' | sort -u | head -2
  tar -tf "$S/$f" | grep -E '/(meson_options\.txt|meson\.options)$' | head -2
done