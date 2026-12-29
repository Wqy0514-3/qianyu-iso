#!/bin/bash
S=/root/qianyu-lfs/sources/s5
for spec in "libevdev-1.13.2.tar.xz:meson_options.txt" "libdisplay-info-0.2.0.tar.xz:meson_options.txt" "libinput-1.26.2.tar.gz:meson_options.txt" "seatd-0.8.0.tar.gz:meson_options.txt" "wayland-1.23.1.tar.xz:meson_options.txt" "wlroots-0.18.1.tar.bz2:meson_options.txt"; do
  f="${spec%%:*}"; o="${spec##*:}"
  echo "=== $f"
  tar -xf "$S/$f" -O --wildcards "*/$o" 2>/dev/null | grep -E "^\s*option\(" | sed -E "s/option\(\s*'([^']+)'.*type\s*:\s*'?([a-z]+)'?.*/\1 (\2)/" | head -40
done