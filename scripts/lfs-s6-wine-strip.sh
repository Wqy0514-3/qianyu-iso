#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
# 去除 Wine 调试符号，压缩镜像体积（不影响运行）
echo "前：$(du -sh /usr/lib/wine | cut -f1)"
find /usr/lib/wine/x86_64-unix -name '*.so' -exec /usr/bin/strip --strip-unneeded {} + 2>/dev/null
find /usr/lib/wine/x86_64-windows -name '*.dll' -exec /usr/bin/strip --strip-debug {} + 2>/dev/null
find /usr/lib/wine/i386-windows -name '*.dll' -exec /usr/bin/strip --strip-debug {} + 2>/dev/null
/usr/bin/strip --strip-unneeded /usr/bin/wineserver /usr/bin/wine /usr/bin/wine-preloader /usr/bin/winebuild /usr/bin/winedump /usr/bin/winegcc 2>/dev/null
echo "后：$(du -sh /usr/lib/wine | cut -f1)"
ls -lh /usr/bin/wineserver /usr/bin/wine | awk '{print $5, $9}'
# 冒烟复测
export WINEPREFIX=/tmp/wp WINEDEBUG=-all HOME=/root WINEDLLOVERRIDES='mscoree,mshtml=' DISPLAY=
timeout -k 5 25 /usr/bin/wine cmd /c ver > /tmp/o1.txt 2>&1; echo "ver_rc=$?"; tail -2 /tmp/o1.txt
timeout -k 5 25 /usr/bin/wine /sources/s6/wine/test/smoke32.exe > /tmp/o2.txt 2>&1; echo "smoke_rc=$?"; tail -2 /tmp/o2.txt
/usr/bin/wineserver -k 2>/dev/null
echo "结束"