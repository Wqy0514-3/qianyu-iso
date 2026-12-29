#!/bin/bash
# 在 chroot 内渲染 qianyu-exe 安装器与桌面动态图标预览（仅验证用）
mkdir -p /sources/preview-exe
/usr/bin/qianyu-exe --preview /sources/preview-exe
ls -l /sources/preview-exe
mkdir -p /sources/preview-ctx
QIANYU_DEMO_CTX=icon /usr/bin/qianyu-desktop --preview /sources/preview-ctx
ls -l /sources/preview-ctx