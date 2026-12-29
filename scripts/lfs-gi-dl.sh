#!/bin/bash
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/dl
mkdir -p "$D"
cd "$D"
get() { # out url
  local out="$1" url="$2"
  [ -s "$out" ] && { echo "已有 $out"; return 0; }
  for i in 1 2 3 4 5; do
    echo "下载 $url (第 $i 次)"
    curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 --max-time 240 -C - -o "$out" "$url" && return 0
    sleep 3
  done
  rm -f "$out"
  return 1
}
get gobject-introspection-1.86.0.tar.xz https://download.gnome.org/sources/gobject-introspection/1.86/gobject-introspection-1.86.0.tar.xz || \
  echo "GNOME 源失败，可改用镜像"
get pygobject-3.54.5.tar.gz https://files.pythonhosted.org/packages/source/P/PyGObject/pygobject-3.54.5.tar.gz || \
  echo "PyPI 源失败"
ls -l
for f in gobject-introspection-1.86.0.tar.xz pygobject-3.54.5.tar.gz; do [ -s "$f" ] && file "$f"; done