#!/bin/bash
# 以 Noto Sans CJK 生成包含 ASCII + 菜单所需汉字的 unicode.pf2，替换 ISO 内 GRUB 字体
set -e
T=/root/qianyu-build/iso_tree
R=/root/qianyu-build/rootfs
CHARS=$(perl -CSD -ne 'while(/([^\x00-\x7f])/g){print ord($1),"\n"}' $T/boot/grub/grub.cfg $T/boot/grub/loopback.cfg | sort -n | uniq)
RANGES=""
add_range() { local r; r=$(printf '0x%x-0x%x' "$1" "$2"); if [ -z "$RANGES" ]; then RANGES="$r"; else RANGES="$RANGES,$r"; fi; }
prev=""; start=""
for c in $CHARS; do
  if [ -z "$start" ]; then start=$c; prev=$c; continue; fi
  if [ $c -eq $((prev+1)) ]; then prev=$c; else add_range $start $prev; start=$c; prev=$c; fi
done
[ -n "$start" ] && add_range $start $prev
grub-mkfont -s 16 -i 2 -o $T/boot/grub/fonts/unicode.pf2 -r "0x20-0x7e,0xa0-0xff,$RANGES" $R/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
ls -la $T/boot/grub/fonts/
# grub.cfg 去掉对 qianyu-zh 的加载（字体已并入 unicode）
sed -i '/^loadfont qianyu-zh$/d' $T/boot/grub/grub.cfg
head -5 $T/boot/grub/grub.cfg
echo FONT_MERGED_OK