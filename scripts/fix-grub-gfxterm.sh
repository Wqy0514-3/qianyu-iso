#!/bin/bash
# 为 grub.cfg 启用 gfxterm 图形终端，使中文菜单可用（配合已合并 CJK 的 unicode.pf2）
set -e
T=/root/qianyu-build/iso_tree
if ! grep -q 'terminal_output gfxterm' $T/boot/grub/grub.cfg; then
python3 - "$T/boot/grub/grub.cfg" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = 'loadfont unicode\n'
new = ('insmod all_video\ninsmod gfxterm\nset gfxmode=auto\n'
       'loadfont unicode\nterminal_output gfxterm\n')
assert old in s
s = s.replace(old, new, 1)
# OEM/memtest 等条目避免中文说明在小字体下过挤——保持现状
open(p, 'w', encoding='utf-8').write(s)
PY
fi
head -12 $T/boot/grub/grub.cfg
echo GFXTERM_OK