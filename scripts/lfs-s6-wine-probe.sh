#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
export WINEPREFIX=/tmp/wp WINEDEBUG=-all HOME=/root WINEDLLOVERRIDES='mscoree,mshtml=' DISPLAY=
echo "== wine cmd /c ver (25s 上限) =="
timeout -k 5 25 /usr/bin/wine cmd /c ver > /tmp/o1.txt 2>&1; echo "ver_rc=$?"
tail -8 /tmp/o1.txt
echo "== smoke32.exe (25s 上限) =="
timeout -k 5 25 /usr/bin/wine /sources/s6/wine/test/smoke32.exe > /tmp/o2.txt 2>&1; echo "smoke_rc=$?"
tail -8 /tmp/o2.txt
echo "== cmd /c ver 输出到独立文件（不经管道）=="
timeout -k 5 25 /usr/bin/wine cmd /c ver > /tmp/o3.txt 2>&1; echo "ver3_rc=$?"; cat /tmp/o3.txt | head -5
echo "== 残留进程 =="
ps aux | grep -E 'wine|explorer|services' | grep -v grep | head -8
/usr/bin/wineserver -k 2>/dev/null
echo "== 自检结束 =="