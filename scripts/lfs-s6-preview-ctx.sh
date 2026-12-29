#!/bin/bash
# 在 chroot 内渲染桌面右键菜单预览（仅验证用，不进入最终系统）
mkdir -p /sources/preview-ctx
/usr/bin/qianyu-desktop --preview /sources/preview-ctx
ls -l /sources/preview-ctx
