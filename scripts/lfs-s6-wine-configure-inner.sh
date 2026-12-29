#!/bin/bash
# chroot 内：配置 wine 9.0（新 WoW64：64 位 Unix + x86_64/i386 PE）
M=/sources/s6/mingw/root
export PATH=$M/usr/bin:$PATH
export LD_LIBRARY_PATH=$M/usr/lib/x86_64-linux-gnu
echo "== pkg-config 探测 =="
for p in wayland-client wayland-protocols xkbcommon x11 xext xcomposite xfixes xrandr xrender xi xcursor freetype2 fontconfig egl gbm alsa gl libudev libxml-2.0 libpng gnutls libpulse; do
  if pkg-config --exists "$p" 2>/dev/null; then echo "有 $p $(pkg-config --modversion $p)"; else echo "缺 $p"; fi
done
echo "== headers =="
for h in /usr/include/X11/Xlib.h /usr/include/EGL/egl.h /usr/include/GL/gl.h /usr/include/wayland-client.h /usr/include/xkbcommon/xkbcommon.h /usr/include/alsa/asoundlib.h /usr/include/libxml2/libxml/parser.h /usr/include/fontconfig/fontconfig.h /usr/include/freetype2/ft2build.h; do
  [ -e "$h" ] && echo "有 $h" || echo "缺 $h"
done
cd /sources/s6/wine/wine-9.0 || exit 1
LOG=/sources/s6/wine/configure.log
echo "开始 configure $(date +%T)"
./configure --prefix=/usr --enable-archs=x86_64,i386 --disable-tests \
  --without-pulse --without-gstreamer --without-gphoto --without-sane --without-cups \
  --without-gnutls --without-oss --without-netapi --without-krb5 --without-v4l2 \
  --without-usb --without-libusb --without-opencl --without-pcap --without-osmesa \
  --without-vulkan > "$LOG" 2>&1
rc=$?
echo "configure rc=$rc $(date +%T)"
grep -E "^(configure: error|.*error:|Wine build|X11|Wayland|OpenGL|EGL|GStreamer)" "$LOG" | head -20
tail -25 "$LOG"
