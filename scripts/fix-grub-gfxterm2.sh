#!/bin/bash
# 为 grub.cfg 启用 gfxterm 图形终端，使中文菜单可用（配合已合并 CJK 的 unicode.pf2）
set -e
T=/root/qianyu-build/iso_tree
if ! grep -q 'terminal_output gfxterm' $T/boot/grub/grub.cfg; then
  perl -0pi -e 's/^loadfont unicode\n/insmod all_video\ninsmod gfxterm\nset gfxmode=auto\nloadfont unicode\nterminal_output gfxterm\n/m' $T/boot/grub/grub.cfg
fi
head -12 $T/boot/grub/grub.cfg
echo GFXTERM_OK