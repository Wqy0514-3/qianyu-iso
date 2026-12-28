#!/bin/bash
F=/root/qianyu-build/rootfs/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
grub-mkfont -v -s 16 -i 2 -o /tmp/t.pf2 -r "0x542f-0x542f" "$F" 2>&1 | head -30
echo "==== without -i"
grub-mkfont -v -s 16 -o /tmp/t2.pf2 -r "0x542f-0x542f" "$F" 2>&1 | head -20
ls /root/qianyu-build/rootfs/usr/share/fonts/truetype/ 2>/dev/null | head