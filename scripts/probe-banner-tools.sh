#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== setup tools in WSL host (python3-pil, librsvg2-bin)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq 2>&1 | tail -1
apt-get install -y -qq python3-pil librsvg2-bin 2>&1 | tail -2
python3 -c 'import PIL; print("PIL OK", PIL.__version__)'
which rsvg-convert
echo "== fonts in rootfs"
find $R/usr/share/fonts -iname 'NotoSansCJK*' 2>/dev/null | head -5
echo "== candidate logo files"
ls -l $R/usr/share/icons/hicolor/scalable/apps/qianyu.svg $R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/splash/images/qianyu.svg 2>/dev/null
find $R -maxdepth 6 -iname '*logo*.png' 2>/dev/null | grep -i qianyu | head -5
echo "== base.iso"
stat -c %s /root/qianyu-build/base.iso; date