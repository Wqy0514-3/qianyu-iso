#!/bin/bash
# qianyu R16：修复「关于此系统」QML 加载失败、恢复桌面壁纸
set -e
R=/root/qianyu-build/rootfs
O=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
mkdir -p "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui" "$O/usr/local/bin"
cp -f "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml" "$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
cp -f "$O/usr/local/bin/qianyu-apply-theme" "$R/usr/local/bin/qianyu-apply-theme"
chmod 755 "$R/usr/local/bin/qianyu-apply-theme"
# 壁纸兜底：确认壁纸文件与壁纸主题存在
ls -la "$R/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png" "$R/usr/share/wallpapers/qianyu/metadata.json" "$R/usr/share/wallpapers/qianyu/metadata.desktop"
# Look&Feel 默认壁纸键同步为 qianyu（与上游 KubuntuLight 写法一致）
for d in "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" "$O/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"; do
  [ -f "$d" ] || continue
  sed -i 's/^Image=.*/Image=qianyu/' "$d"
done
# 原先写进 [kdeglobals][General] 的 Xft 键位置不正确（应放在独立的 [General] 组），改为规范的 [General] 组追加
for k in "$R/etc/xdg/kdeglobals" "$R/etc/skel/.config/kdeglobals" "$O/etc/xdg/kdeglobals" "$R/etc/qianyu/templates/kdeglobals.append" "$O/etc/qianyu/templates/kdeglobals.append" "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" "$O/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"; do
  [ -f "$k" ] || continue
  sed -i '/^XftAntialias=true$/d; /^XftHintStyle=hintslight$/d; /^XftSubPixel=none$/d' "$k"
  if ! grep -q '^\[General\]$' "$k"; then
    printf '\n[General]\nXftAntialias=true\nXftHintStyle=hintslight\nXftSubPixel=none\n' >> "$k"
  else
    awk 'BEGIN{done=0} /^\[General\]$/{print; if(!done){print "XftAntialias=true"; print "XftHintStyle=hintslight"; print "XftSubPixel=none"; done=1}; next} {print}' "$k" > "$k.tmp" && mv "$k.tmp" "$k"
  fi
done
# 桌面快捷方式：保证全部中文（补充中文 Name 与中文注释，Cover 默认）
echo "r16 fixes done"