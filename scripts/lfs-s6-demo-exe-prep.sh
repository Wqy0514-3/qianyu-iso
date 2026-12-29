#!/bin/bash
set -e
L=/root/qianyu-lfs/lfs
# 清理 chroot 测试在 root 家目录留下的 wineboot 残留
rm -rf "$L/root/.local" "$L/root/.config"
rm -f "$L/tmp/t32.exe" "$L/tmp/t64.exe"
mkdir -p "$L/root/下载" "$L/root/.local/share/qianyu/desktop"
cp -f /root/qianyu-lfs/sources/s6/wine/test/qianyu-test32.exe "$L/root/下载/示例工具.exe"
chmod 644 "$L/root/下载/示例工具.exe"
cat > "$L/root/.local/share/qianyu/desktop/demo.conf" <<'EOF'
# qianyu 桌面快捷方式（演示用，验证动态图标；重建干净镜像前删除）
slug=demo
name=示例软件
cmd=/usr/bin/qianyu-exe --launch demo
uninstall=/usr/bin/qianyu-exe --uninstall demo
icon=exe
EOF
printf '/root/下载/示例工具.exe\n' > "$L/etc/qianyu/demo-exe"
ls -l "$L/root/下载" "$L/root/.local/share/qianyu/desktop" "$L/etc/qianyu/demo-exe"
cat "$L/etc/qianyu/demo-exe"