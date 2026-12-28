#!/bin/bash
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
umount /mnt/qvendor 2>/dev/null || true
grep -q '1.1 补充说明（R3）' $R/etc/qianyu/AGENTS.md || cat >> $R/etc/qianyu/AGENTS.md <<'EOF'

## 1.1 补充说明（R3）
- 用户主目录采用中文命名：桌面 / 下载 / 文档 / 音乐 / 图片 / 视频 / 模板 / 公共。
- 已禁用 Discover 更新通知（避免英文 “Upgrade” 弹窗与后台联网检查），Discover 应用仍可手动打开。
- Firefox 默认首选项位于 /usr/lib/firefox/defaults/pref/qianyu-prefs.js（跳过首次运行条款弹窗、关闭遥测）。
EOF
cp -f $R/etc/qianyu/AGENTS.md $OV/etc/qianyu/AGENTS.md
grep -c 'R3' $R/etc/qianyu/AGENTS.md
echo R3_DONE