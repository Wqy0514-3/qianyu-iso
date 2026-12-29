#!/bin/bash
# 下载 Waydroid Android 镜像（lineage-20.0 x86_64 VANILLA system + MAINLINE vendor）
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/img
mkdir -p "$D"; cd "$D"; echo START > status.txt
SYS=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
VEN=lineage-20.0-20260927-MAINLINE-waydroid_x86_64-vendor.zip
dl() { # file url
  local n="$1" u="$2"
  if [ -s "$n" ]; then echo "HAVE $n $(stat -c %s "$n")" >> status.txt; return 0; fi
  for i in 1 2 3 4 5 6; do
    echo "TRY $i $n" >> status.txt
    curl -fL --retry 3 --retry-delay 3 --connect-timeout 25 --max-time 3600 -C - -o "$n" "$u" >> "dl_$n.log" 2>&1 && { echo "OK $n $(stat -c %s "$n")" >> status.txt; return 0; }
    sleep 3
  done
  echo "FAIL $n" >> status.txt; return 1
}
dl system.zip "https://master.dl.sourceforge.net/project/waydroid/images/system/lineage/waydroid_x86_64/$SYS?viasf=1"
dl vendor.zip "https://master.dl.sourceforge.net/project/waydroid/images/vendor/waydroid_x86_64/$VEN?viasf=1"
echo ALLDONE >> status.txt