#!/bin/bash
set -e
# 仅用于验证 Wine Wayland 窗口：在真实桌面会话自动运行 qianyu-exe --cli 安装并启动测试 exe（不提交到 system-files）
L=/root/qianyu-lfs/lfs
mkdir -p "$L/root/下载"
cp -f /root/qianyu-lfs/sources/s6/wine/test/qianyu-test32.exe "$L/root/下载/示例工具.exe"
chmod 644 "$L/root/下载/示例工具.exe"
if ! grep -q 'TEST-WINE-AUTO' "$L/etc/xdg/labwc/autostart"; then
cat >> "$L/etc/xdg/labwc/autostart" <<'EOF'

# TEST-WINE-AUTO（仅本镜像验证用，重建干净镜像前还原）
( sleep 6; HOME=/root /usr/bin/qianyu-exe --cli "/root/下载/示例工具.exe" >> /var/log/qianyu/session.log 2>&1 ) &
EOF
fi
tail -3 "$L/etc/xdg/labwc/autostart"