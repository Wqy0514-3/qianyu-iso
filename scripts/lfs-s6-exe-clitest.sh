#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
# chroot 内完整验证 qianyu-exe --cli：安装 → 桌面快捷方式 → 兼容层初始化 → 启动 → 卸载
export HOME=/tmp/qh WINEDEBUG=-all
rm -rf /tmp/qh /tmp/wp; mkdir -p /tmp/qh
echo "== --info =="
/usr/bin/qianyu-exe --info /sources/s6/wine/test/qianyu-test32.exe
echo "== --cli 安装并启动 =="
timeout -k 5 150 /usr/bin/qianyu-exe --cli /sources/s6/wine/test/qianyu-test32.exe > /tmp/cli.log 2>&1; echo "cli_rc=$?"
cat /tmp/cli.log
echo "== 应用目录与桌面快捷方式 =="
find /tmp/qh/.local/share/qianyu -maxdepth 3 -not -path '*/wineprefix/*' | sort | head -20
cat /tmp/qh/.local/share/qianyu/desktop/qianyu_test32.conf 2>/dev/null
echo "== 兼容层注册表 Wayland 驱动 =="
grep -A3 'Wine\\\\Drivers' /tmp/qh/.local/share/qianyu/wineprefix/user.reg 2>/dev/null | head -6
sleep 10
echo "== 运行日志尾部 =="
tail -12 /var/log/qianyu/wine.log 2>/dev/null
echo "== 进程 =="
ps aux | grep -E 'wine|app.exe|explorer' | grep -v grep | head -8
/usr/bin/wineserver -k 2>/dev/null
sleep 1
echo "== 卸载 =="
/usr/bin/qianyu-exe --uninstall qianyu_test32; echo "uninstall_rc=$?"
ls /tmp/qh/.local/share/qianyu/apps 2>/dev/null; ls /tmp/qh/.local/share/qianyu/desktop 2>/dev/null
echo "== 结束 =="