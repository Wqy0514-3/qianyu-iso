#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "== 64-bit libs presence =="
for f in libfreetype.so.6 libfontconfig.so.1 libasound.so.2 libpulse.so.0 libgstreamer-1.0.so.0 libgphoto2.so.6 libusb-1.0.so.0 libpcap.so.0.8 libunwind.so.8 libX11.so.6 libXext.so.6 libglib-2.0.so.0 libGL.so.1 libEGL.so.1 libgbm.so.1 libdrm.so.2 libvulkan.so.1 libcapi20.so.3 libudev.so.1 libepoxy.so.0 libpixman-1.so.0 libpng16.so.16 libjpeg.so.8 libxml2.so.2 libgnutls.so.30 libgmp.so.10 libnettle.so.8 libhogweed.so.6 libtasn1.so.6 libp11-kit.so.0 libidn2.so.0 libunistring.so.5 libzstd.so.1 liblzma.so.5 libbz2.so.1.0 libbrotlidec.so.1 libz.so.1 libgobject-2.0.so.0 libgio-2.0.so.0 libffi.so.8 libpcre2-8.so.0 libmount.so.1 libselinux.so.1 libblkid.so.1 libcap.so.2 libgcrypt.so.20 libgpg-error.so.0; do
  found=""
  for d in "$L/lib" "$L/usr/lib" "$L/lib/x86_64-linux-gnu" "$L/usr/lib/x86_64-linux-gnu"; do
    if [ -e "$d/$f" ]; then found="$d"; break; fi
  done
  if [ -n "$found" ]; then echo "有 $f ($found)"; else echo "缺 $f"; fi
done
echo "== dirs =="
for d in "$L/usr/lib/x86_64-linux-gnu" "$L/lib/x86_64-linux-gnu" "$L/usr/lib/dri" "$L/usr/lib/xorg" "$L/usr/share/X11" "$L/usr/share/fonts" "$L/etc/fonts"; do
  echo "$d: $(ls "$d" 2>/dev/null | wc -l) 项"
done
echo "== glib version =="
ls "$L/usr/lib/" | grep -E '^libglib-2\.0\.so' | head -3
ls "$L/usr/lib/x86_64-linux-gnu/" 2>/dev/null | head -5
echo "== fonts =="
ls "$L/usr/share/fonts" 2>/dev/null | head
ls "$L/etc/fonts" 2>/dev/null | head