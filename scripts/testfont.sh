#!/bin/bash
F=/root/qianyu-build/rootfs/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
for i in 0 2 3; do
  echo "== index $i =="
  grub-mkfont -v -s 16 -i $i -o /tmp/t$i.pf2 -r "0x20-0x7e,0x542f-0x542f,0x52a8-0x52a8,0x542f-0x52a8" "$F" 2>&1 | tail -5
  ls -la /tmp/t$i.pf2 2>/dev/null
done