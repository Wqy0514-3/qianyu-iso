#!/bin/bash
for u in \
 https://deb.debian.org/debian/pool/main/f/fontconfig/fontconfig_2.15.0.orig.tar.xz \
 https://mirrors.ustc.edu.cn/debian/pool/main/f/fontconfig/fontconfig_2.15.0.orig.tar.xz \
 https://mirrors.ustc.edu.cn/debian/pool/main/m/mesa/mesa_25.0.4.orig.tar.xz \
 https://mirrors.kernel.org/debian/pool/main/f/fontconfig/fontconfig_2.15.0.orig.tar.xz \
 https://mirrors.kernel.org/debian/pool/main/libd/libdrm/libdrm-2.4.123.orig.tar.xz \
 https://mirrors.ustc.edu.cn/debian/pool/main/libd/libdrm/libdrm-2.4.123.orig.tar.xz \
 https://mirrors.ustc.edu.cn/debian/pool/main/libe/libevdev/libevdev_1.13.2.orig.tar.xz \
 https://mirrors.kernel.org/debian/pool/main/libe/libevdev/libevdev_1.13.2.orig.tar.xz ; do
  code=$(curl -sIL --connect-timeout 12 -m 25 -o /dev/null -w '%{http_code}' "$u")
  printf '%s %s\n' "$code" "$u"
done