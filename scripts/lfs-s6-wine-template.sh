#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
# 在 chroot 内预生成干净的 Wine 兼容层模板（等待 wineserver 完全退出后再复制，避免复制到写了一半的文件）
export WINEPREFIX=/root/.local/share/qianyu/wineprefix HOME=/root WINEDEBUG=err+all,warn+all WINEDLLOVERRIDES='mscoree,mshtml=' DISPLAY=
rm -rf "$WINEPREFIX" /root/.local /root/.config
mkdir -p "$(dirname "$WINEPREFIX")" /var/log/qianyu
echo "== wineboot --init =="
timeout -k 5 180 /usr/bin/wineboot --init > /var/log/qianyu/wine.log 2>&1; echo "wineboot_rc=$?"
echo "== 等待 Wine 后台进程全部退出 =="
timeout -k 5 60 /usr/bin/wineserver -w; echo "wait_rc=$?"
echo "== 设置 Wayland 图形驱动 =="
timeout -k 5 60 /usr/bin/wine reg add 'HKCU\Software\Wine\Drivers' /v Graphics /d wayland /f >> /var/log/qianyu/wine.log 2>&1; echo "reg_rc=$?"
timeout -k 5 60 /usr/bin/wineserver -w; echo "wait2_rc=$?"
/usr/bin/wineserver -k 2>/dev/null; sleep 2
ps aux | grep -E 'wine|wineserver' | grep -v grep | head -3
grep -A3 'Wine\\\\Drivers' "$WINEPREFIX/user.reg" | head -5
touch "$WINEPREFIX/.qianyu-ready"
rm -rf /usr/share/qianyu/wineprefix-template
cp -a "$WINEPREFIX" /usr/share/qianyu/wineprefix-template
chmod -R a+rX /usr/share/qianyu/wineprefix-template
rm -rf /root/.local /root/.config /var/log/qianyu/wine.log
du -sh /usr/share/qianyu/wineprefix-template
echo "模板 wow64.dll: $(stat -c '%s' /usr/share/qianyu/wineprefix-template/drive_c/windows/system32/wow64.dll)"
echo "== 模板自检：复制到 /root/tplcheck 并运行 32 位窗口/控制台程序 =="
rm -rf /root/tplcheck; mkdir -p /root/tplcheck; cp -al /usr/share/qianyu/wineprefix-template/. /root/tplcheck/
cp -f /usr/share/qianyu/wineprefix-template/*.reg /root/tplcheck/ 2>/dev/null
mkdir -p /root/tapp; cp /sources/s6/wine/test/smoke32.exe /root/tapp/smoke.exe
cd /root/tapp
WINEPREFIX=/root/tplcheck timeout -k 5 30 /usr/bin/wine ./smoke.exe > /tmp/o1.txt 2>&1; echo "smoke_rc=$?"; grep -E 'QIANYU|err:module|could not' /tmp/o1.txt | head -4
WINEPREFIX=/root/tplcheck timeout -k 5 60 /usr/bin/wineserver -w
WINEPREFIX=/root/tplcheck /usr/bin/wineserver -k 2>/dev/null
cd /; rm -rf /root/tplcheck /root/tapp /tmp/o1.txt
echo "结束"