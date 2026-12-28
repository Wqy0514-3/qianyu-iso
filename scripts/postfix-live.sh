#!/bin/bash
# 在 rootfs / iso_tree 上做 live 体验修复（可重复执行）：
#  1) 移除 Kubuntu live 引导前端，让自动登录直接进入 Plasma 桌面
#  2) 修正 look-and-feel 默认壁纸为 qianyu
#  3) 生成 GRUB 中文子集字体并在 grub.cfg / loopback.cfg 中加载
set -e
B=/root/qianyu-build
R=$B/rootfs
T=$B/iso_tree

echo "[1/3] 移除 kubuntu-live-environment 会话入口"
rm -f $R/usr/share/xsessions/kubuntu-live-environment.desktop
ls $R/usr/share/xsessions/

echo "[2/3] 修正 LnF 默认壁纸"
D=$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults
sed -i -e 's/^Image=KubuntuLight/Image=qianyu/' -e 's/^defaultWallpaperTheme=KubuntuLight/defaultWallpaperTheme=qianyu/' $D
if ! grep -q '^Image=qianyu' $D; then
  printf '\n[Wallpaper]\nImage=qianyu\ndefaultWallpaperTheme=qianyu\n' >> $D
fi
grep -n -A3 '\[Wallpaper\]' $D

echo "[3/3] 生成 GRUB 中文子集字体"
CHARS=$(perl -CSD -ne 'while(/([^\x00-\x7f])/g){print ord($1),"\n"}' $T/boot/grub/grub.cfg $T/boot/grub/loopback.cfg | sort -n | uniq)
RANGES=""
add_range() { # $1 from, $2 to (十进制)
  local r
  r=$(printf '0x%x-0x%x' "$1" "$2")
  if [ -z "$RANGES" ]; then RANGES="$r"; else RANGES="$RANGES,$r"; fi
}
prev=""; start=""
for c in $CHARS; do
  if [ -z "$start" ]; then start=$c; prev=$c; continue; fi
  if [ $c -eq $((prev+1)) ]; then prev=$c; else add_range $start $prev; start=$c; prev=$c; fi
done
[ -n "$start" ] && add_range $start $prev
echo "CJK ranges: $RANGES"
grub-mkfont -s 16 -i 2 -o $T/boot/grub/fonts/qianyu-zh.pf2 -r "0x20-0x7e,$RANGES" $R/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
ls -la $T/boot/grub/fonts/

if ! grep -q 'qianyu-zh' $T/boot/grub/grub.cfg; then
  sed -i 's|^loadfont unicode$|loadfont unicode\nloadfont qianyu-zh|' $T/boot/grub/grub.cfg
fi
if ! grep -q 'qianyu-zh' $T/boot/grub/loopback.cfg; then
  sed -i '1i if [ -f /boot/grub/fonts/qianyu-zh.pf2 ]; then loadfont /boot/grub/fonts/qianyu-zh.pf2; fi' $T/boot/grub/loopback.cfg
fi
head -6 $T/boot/grub/grub.cfg
echo "POSTFIX_OK"