#!/bin/bash
export PATH=/usr/bin:/usr/sbin LC_ALL=C
LOG=/tmp/s4-inner.log
: > "$LOG"
echo "== fc-list zh ==" >> "$LOG"
fc-list :lang=zh family 2>&1 | sort -u | head -8 >> "$LOG"
echo "== fc-match ==" >> "$LOG"
fc-match sans-serif >> "$LOG" 2>&1
fc-match "sans-serif:lang=zh-cn" >> "$LOG" 2>&1
fc-match monospace >> "$LOG" 2>&1
fc-match emoji >> "$LOG" 2>&1
echo "== libs ==" >> "$LOG"
for p in wayland-client wayland-server wayland-egl xkbcommon libinput libdrm gbm egl glesv2 wlroots-0.18 freetype2 fontconfig pixman-1 libseat glib-2.0; do
  printf '%-16s %s\n' "$p" "$(pkg-config --modversion $p 2>/dev/null || echo MISSING)" >> "$LOG"
done
for f in /usr/lib/libEGL.so.1 /usr/lib/libGLESv2.so.2 /usr/lib/libgbm.so.1 /usr/lib/libwlroots-0.18.so.1; do ls -l $f >> "$LOG" 2>&1 | awk '{print $5, $9, $10, $11}'; done
echo "== mesa dri ==" >> "$LOG"
ls /usr/lib/x86_64-linux-gnu/dri /usr/lib/dri 2>/dev/null | head -10 >> "$LOG"
ls /usr/lib/dri/*.so 2>/dev/null | head >> "$LOG"
echo "VERIFY-DONE rc=$?" >> "$LOG"