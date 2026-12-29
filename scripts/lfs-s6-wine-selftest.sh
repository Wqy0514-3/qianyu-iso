#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
# chroot 内冒烟测试 Wine 9.0（新 WoW64：64 位 Unix + x86_64/i386 PE）
echo "== Wine 版本 =="
/usr/bin/wine --version 2>&1
echo "== 体积 =="
du -sh /usr/lib/wine /usr/bin/wine* 2>/dev/null | sort -h | tail -4
export WINEPREFIX=/tmp/wp WINEDEBUG=-all HOME=/root WINEDLLOVERRIDES='mscoree,mshtml='
rm -rf /tmp/wp; mkdir -p /tmp/wp
echo "== wineboot --init =="
timeout 180 /usr/bin/wineboot --init 2>&1 | tail -5; echo "wineboot_rc=${PIPESTATUS[0]}"
echo "== 注册表设置 Wayland 驱动 =="
timeout 60 /usr/bin/wine reg add 'HKCU\Software\Wine\Drivers' /v Graphics /d wayland /f 2>&1 | tail -3; echo "reg_rc=${PIPESTATUS[0]}"
grep -n -A3 'Wine\\\\Drivers' /tmp/wp/user.reg 2>/dev/null | head -8
echo "== cmd /c ver =="
timeout 60 /usr/bin/wine cmd /c ver 2>&1 | tail -5; echo "ver_rc=${PIPESTATUS[0]}"
echo "== 32 位控制台程序 smoke32.exe =="
timeout 60 /usr/bin/wine /sources/s6/wine/test/smoke32.exe 2>&1 | tail -5; echo "smoke32_rc=${PIPESTATUS[0]}"
echo "== 32 位窗口程序（无显示环境，验证加载器/PE 能启动）=="
timeout 40 /usr/bin/wine /sources/s6/wine/test/qianyu-test32.exe 2>&1 | tail -8; echo "gui32_rc=${PIPESTATUS[0]}"
echo "== 64 位窗口程序 =="
timeout 40 /usr/bin/wine /sources/s6/wine/test/qianyu-test64.exe 2>&1 | tail -8; echo "gui64_rc=${PIPESTATUS[0]}"
ls /tmp/wp/drive_c/windows/system32 | wc -l
ls /tmp/wp/drive_c/windows/syswow64 2>/dev/null | wc -l
echo "== 自检结束 =="