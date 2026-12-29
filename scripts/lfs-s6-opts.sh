#!/bin/bash
D=/root/qianyu-lfs/sources/s6
for f in atk-2.36.0.tar.xz at-spi2-core-2.61.0.tar.xz gdk-pixbuf-2.44.6.tar.xz gtk-3.24.49.tar.xz libepoxy-1.5.10.tar.gz; do
  echo "===== $f ====="
  tar -tf "$D/$f" 2>/dev/null | grep -E 'meson_options.txt$|meson.options$' | head -2
  o=$(tar -tf "$D/$f" 2>/dev/null | grep -E 'meson_options.txt$|meson.options$' | head -1)
  if [ -n "$o" ]; then tar -xOf "$D/$f" "$o" 2>/dev/null | grep -oE "option\('[^']+'" | sed "s/option('//" | tr "\n" " "; echo; fi
  tar -tf "$D/$f" 2>/dev/null | head -1
  tar -tf "$D/$f" 2>/dev/null | grep -E '(^|/)configure$' | head -1
done