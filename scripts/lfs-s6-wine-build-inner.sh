#!/bin/bash
# chroot 内：编译并安装 wine 9.0（新 WoW64：x86_64 + i386 PE，Unix 侧仅 64 位）
M=/sources/s6/mingw/root
export PATH=$M/usr/bin:$PATH
export LD_LIBRARY_PATH=$M/usr/lib/x86_64-linux-gnu
cd /sources/s6/wine/wine-9.0 || exit 1
echo "开始 make $(date +%T)" > /sources/s6/wine/build.rc
make -j6 > /sources/s6/wine/build.log 2>&1
rc=$?
echo "make_rc=$rc $(date +%T)" >> /sources/s6/wine/build.rc
if [ $rc -eq 0 ]; then
  make install > /sources/s6/wine/install.log 2>&1
  echo "install_rc=$? $(date +%T)" >> /sources/s6/wine/build.rc
fi
cat /sources/s6/wine/build.rc