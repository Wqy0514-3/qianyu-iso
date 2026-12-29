#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
export HOME=/root WINEDLLOVERRIDES='mscoree,mshtml=' DISPLAY= WINEDEBUG=err+all
T=/usr/share/qianyu/wineprefix-template
rm -rf /root/pb /root/pf /root/pa_apps; mkdir -p /root/pa_apps
cp /sources/s6/wine/test/qianyu-test32.exe /root/pa_apps/app.exe
cp -a "$T" /root/pb
echo "== 经 symlink 访问 wow64.dll =="
ls -l /root/pb/dosdevices/c:/windows/system32/wow64.dll
od -An -tx1 -N4 /root/pb/dosdevices/c:/windows/system32/wow64.dll
echo "== 模板 vs 新鲜前缀 该文件对比 =="
stat -c '%i %h %s %a %n' "$T/drive_c/windows/system32/wow64.dll" /root/pb/drive_c/windows/system32/wow64.dll
echo "== 新鲜 wineboot 前缀 /root/pf =="
mkdir -p /root/pf
WINEPREFIX=/root/pf timeout -k 5 60 /usr/bin/wineboot --init > /tmp/wb.txt 2>&1; echo "wb rc=$?"; tail -3 /tmp/wb.txt
stat -c '%i %h %s %a %n' /root/pf/drive_c/windows/system32/wow64.dll
WINEPREFIX=/root/pf /usr/bin/wineserver -k 2>/dev/null
cd /root/pa_apps
WINEPREFIX=/root/pf timeout -k 5 20 /usr/bin/wine ./app.exe > /tmp/of.txt 2>&1; echo "fresh run rc=$?"; head -4 /tmp/of.txt
WINEPREFIX=/root/pf /usr/bin/wineserver -k 2>/dev/null
echo "== 模板前缀重新 wineboot -u =="
WINEPREFIX=/root/pb timeout -k 5 60 /usr/bin/wineboot -u > /tmp/wbu.txt 2>&1; echo "wbu rc=$?"; tail -3 /tmp/wbu.txt
WINEPREFIX=/root/pb /usr/bin/wineserver -k 2>/dev/null
cd /root/pa_apps
WINEPREFIX=/root/pb timeout -k 5 20 /usr/bin/wine ./app.exe > /tmp/ob.txt 2>&1; echo "tpl-updated run rc=$?"; head -4 /tmp/ob.txt
WINEPREFIX=/root/pb /usr/bin/wineserver -k 2>/dev/null
rm -rf /root/pb /root/pf /root/pa_apps /tmp/wb.txt /tmp/wbu.txt /tmp/of.txt /tmp/ob.txt
echo 结束