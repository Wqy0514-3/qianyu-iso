#!/bin/bash
# 为 GRUB 增加中文翻译与符号字形（箭头/制表符/几何图形等）
set -e
T=/root/qianyu-build/iso_tree
R=/root/qianyu-build/rootfs
mkdir -p $T/boot/grub/locale
cp -f $R/usr/share/locale-langpack/zh_CN/LC_MESSAGES/grub.mo $T/boot/grub/locale/zh_CN.mo
ls -la $T/boot/grub/locale/
CHARS=$(perl -CSD -ne 'while(/([^\x00-\x7f])/g){print ord($1),"\n"}' $T/boot/grub/grub.cfg $T/boot/grub/loopback.cfg | sort -n | uniq)
RANGES=""
add_range() { local r; r=$(printf '0x%x-0x%x' "$1" "$2"); if [ -z "$RANGES" ]; then RANGES="$r"; else RANGES="$RANGES,$r"; fi; }
prev=""; start=""
for c in $CHARS; do
  if [ -z "$start" ]; then start=$c; prev=$c; continue; fi
  if [ $c -eq $((prev+1)) ]; then prev=$c; else add_range $start $prev; start=$c; prev=$c; fi
done
[ -n "$start" ] && add_range $start $prev
grub-mkfont -s 16 -i 2 -o $T/boot/grub/fonts/unicode.pf2 \
  -r "0x20-0x7e,0xa0-0xff,0x2000-0x27bf,0xff00-0xffef,$RANGES" \
  $R/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
rm -f $T/boot/grub/fonts/qianyu-zh.pf2
if ! grep -q '^set lang=' $T/boot/grub/grub.cfg; then
  perl -0pi -e 's/^set default=0\n/set default=0\ninsmod gettext\nset lang=zh_CN\n/m' $T/boot/grub/grub.cfg
fi
ls -la $T/boot/grub/fonts/
head -10 $T/boot/grub/grub.cfg
echo GRUB_ZH_OK