#!/bin/bash
cd /root/qianyu-lfs/sources || exit 1
N=expat-2.6.2.tar.xz
rm -f "$N" "$N.part"
for u in \
 "https://downloads.sourceforge.net/expat/expat-2.6.2.tar.xz" \
 "https://mirrors.aliyun.com/debian/pool/main/e/expat/expat_2.6.2.orig.tar.xz" \
 "https://mirrors.tuna.tsinghua.edu.cn/debian/pool/main/e/expat/expat_2.6.2.orig.tar.xz" \
 "https://gitlab.com/libexpat/libexpat/-/archive/R_2_6_2/expat-R_2_6_2.tar.gz" \
 "https://github.com/libexpat/libexpat/releases/download/R_2_6_2/expat-2.6.2.tar.xz" ; do
  echo "== try $u"
  if wget -q --tries=1 --timeout=20 -O "$N.part" "$u" && tar -tf "$N.part" >/dev/null 2>&1; then
    mv "$N.part" "$N"; echo "OK $u $(stat -c%s "$N")"; ls -l "$N"; exit 0
  else
    echo "fail rc=$?"; rm -f "$N.part"
  fi
done
echo "ALL FAIL"
echo "== kernel progress:"; ls -l /root/qianyu-lfs/sources/linux-6.8.12.tar.xz