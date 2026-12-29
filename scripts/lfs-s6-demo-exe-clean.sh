#!/bin/bash
set -e
L=/root/qianyu-lfs/lfs
rm -f "$L/etc/qianyu/demo-exe"
rm -rf "$L/root/.local" "$L/root/下载" "$L/root/.config"
rm -f "$L/tmp/t32.exe" "$L/tmp/t64.exe" "$L/tmp/lfs-s6-wine-"*.sh "$L/tmp/s4-inner.log"
echo "已清理演示标记、示例程序与测试残留："
ls "$L/etc/qianyu/" | tr '\n' ' '; echo
ls -la "$L/root/" | head -12