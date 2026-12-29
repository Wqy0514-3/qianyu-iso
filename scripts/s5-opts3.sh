#!/bin/bash
cd /tmp/optprobe || exit 1
for d in glib-* cairo-* fribidi-* pango-* labwc-*; do
  of=$(ls "$d"/meson.options "$d"/meson_options.txt 2>/dev/null | head -1)
  echo "#### $d ($of)"
  [ -n "$of" ] || continue
  tr '\n' ' ' < "$of" | sed "s/option(/\noption(/g" | grep -oE "^option\( *'[^']+'.{0,200}" | sed -E "s/\s+/ /g" | cut -c1-190
done