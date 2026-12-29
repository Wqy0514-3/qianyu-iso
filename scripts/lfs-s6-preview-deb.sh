#!/bin/bash
# 在 chroot 内渲染 qianyu-deb 安装器预览（仅验证用）
mkdir -p /sources/preview-deb
/usr/bin/qianyu-deb --preview /sources/preview-deb
ls -l /sources/preview-deb
