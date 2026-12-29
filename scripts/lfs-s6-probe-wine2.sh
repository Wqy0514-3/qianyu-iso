#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "== Xwayland / Xorg =="
ls -l "$L/usr/bin/" | grep -iE 'xwayland|xorg|weston' || echo none
ls "$L/usr/lib/xorg" 2>/dev/null | head
echo "== LFS libs of interest (64-bit) =="
for f in libfreetype.so.6 libfontconfig.so.1 libasound.so.2 libpulse.so.0 libgstreamer-1.0.so.0 libgphoto2.so.6 libusb-1.0.so.0 libpcap.so.0.8 libunwind.so.8 libX11.so.6 libXext.so.6 libglib-2.0.so.0 libGL.so.1 libEGL.so.1 libvulkan.so.1 libcapi20.so.3 libudev.so.1; do
  if ls "$L/usr/lib/$f" "$L/lib/$f" "$L/usr/lib/x86_64-linux-gnu/$f" >/dev/null 2>&1; then echo "有 $f"; else echo "缺 $f"; fi
done
echo "== labwc xwayland =="
grep -ri xwayland "$L/etc/xdg/labwc" 2>/dev/null | head
ls "$L/etc/xdg/labwc"
echo "== mesa =="
ls "$L/usr/lib/dri" 2>/dev/null | head
echo "== LFS has dpkg-deb on host =="
which dpkg-deb ar