#!/bin/bash
# 生成 GRUB unicode.pf2：ASCII/拉丁 + 符号 + 菜单与翻译中的所有汉字及中文标点
set -e
T=/root/qianyu-build/iso_tree
R=/root/qianyu-build/rootfs
CHARS=$(
  perl -CSD -ne 'while(/([\x{2e80}-\x{9fff}\x{3000}-\x{303f}\x{ff00}-\x{ffef}])/g){print ord($1),"\n"}' $T/boot/grub/grub.cfg $T/boot/grub/loopback.cfg $T/boot/grub/locale/zh_CN.mo 2>/dev/null | sort -un
)
echo "字符数量: $(echo "$CHARS" | wc -l)"
RANGES=""
add_range() { local r; r=$(printf '0x%x-0x%x' "$1" "$2"); if [ -z "$RANGES" ]; then RANGES="$r"; else RANGES="$RANGES,$r"; fi; }
prev=""; start=""
for c in $CHARS; do
  if [ -z "$start" ]; then start=$c; prev=$c; continue; fi
  if [ $c -eq $((prev+1)) ]; then prev=$c; else add_range $start $prev; start=$c; prev=$c; fi
done
[ -n "$start" ] && add_range $start $prev
grub-mkfont -v -s 16 -i 2 -o $T/boot/grub/fonts/unicode.pf2 \
  -r "0x20-0x7e,0xa0-0xff,0x2010-0x2027,0x2190-0x21ff,0x2500-0x257f,0x25a0-0x25ff,$RANGES" \
  $R/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc 2>&1 | grep -E "Number of glyph|error" || true
ls -la $T/boot/grub/fonts/
echo GRUB_ZH4_OK