#!/bin/bash
export PATH=/usr/bin:/usr/sbin LC_ALL=C
LOG=/tmp/s4-inner.log
: > "$LOG"
echo "== toolchain versions ==" >> "$LOG"
for p in glib-2.0 gio-2.0 gobject-2.0 cairo pango pangocairo harfbuzz fontconfig freetype2 pixman-1 libpng libdrm wayland-client wayland-server xkbcommon libinput libseat wlroots-0.18 libsfdo-basedir egl glesv2 gbm; do
  printf '%-18s %s\n' "$p" "$(pkg-config --modversion $p 2>/dev/null || echo MISSING)" >> "$LOG"
done
echo "== binaries ==" >> "$LOG"
meson --version >> "$LOG" 2>&1
labwc --version >> "$LOG" 2>&1
echo "== labwc ldd ==" >> "$LOG"
ldd /usr/bin/labwc 2>&1 | awk '{print $1, $NF}' | head -40 >> "$LOG"
echo "== fc-match ==" >> "$LOG"
fc-match sans-serif >> "$LOG" 2>&1
fc-match emoji >> "$LOG" 2>&1
echo "== missing libs check ==" >> "$LOG"
( ldd /usr/bin/labwc; ldd /usr/lib/libwlroots-0.18.so; ldd /usr/lib/libpango-1.0.so.0 ) 2>/dev/null | grep "not found" | sort -u >> "$LOG"
echo "(missing-libs-end)" >> "$LOG"
echo "VERIFY2-DONE" >> "$LOG"