#!/bin/bash
# qianyu 1.1 R11：Calamares 欢迎页 requirements 的 internet 检查在国内访问 lubuntu.me 超时会卡在“等待 1 个模块” → 移除该在线检查
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
F=$R/etc/calamares/modules/welcome.conf
sed -i 's#internetCheckUrl:.*#internetCheckUrl:\thttps://qy69.cn#' "$F"
sed -i '/^[[:space:]]*-[[:space:]]*internet[[:space:]]*$/d' "$F"
grep -n 'internet\|check:\|  *- ' "$F" | head -20
mkdir -p "$OV/etc/calamares/modules"
cp -f "$F" "$OV/etc/calamares/modules/welcome.conf"
echo R11_OK