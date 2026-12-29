#!/bin/bash
# qianyu R16：修复「关于此系统」QML 加载失败、恢复桌面壁纸、清理不规范的 Xft 键
set -e
R=/root/qianyu-build/rootfs
O=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
A=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/assets

mkdir -p "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui" "$O/usr/local/bin"
cp -f "$A/about-main.qml" "$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
cp -f "$A/about-main.qml" "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
cp -f "$A/qianyu-apply-theme" "$R/usr/local/bin/qianyu-apply-theme"
cp -f "$A/qianyu-apply-theme" "$O/usr/local/bin/qianyu-apply-theme"
chmod 755 "$R/usr/local/bin/qianyu-apply-theme" "$O/usr/local/bin/qianyu-apply-theme"
chmod 644 "$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"

echo "--- wallpaper assets"
ls -la "$R/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png" "$R/usr/share/wallpapers/qianyu/metadata.json" "$R/usr/share/wallpapers/qianyu/metadata.desktop"

# Look&Feel 默认壁纸键与上游一致：Image=<壁纸主题名>
for d in "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" "$O/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"; do
  [ -f "$d" ] || continue
  sed -i 's/^Image=.*/Image=qianyu/' "$d"
done

# 把 Xft 渲染键从 [kdeglobals][General] / [KDE] 挪到规范的独立 [General] 组（同时保留原有字体字号 11pt）
for k in "$R/etc/xdg/kdeglobals" "$R/etc/skel/.config/kdeglobals" "$O/etc/xdg/kdeglobals" "$R/etc/qianyu/templates/kdeglobals.append" "$O/etc/qianyu/templates/kdeglobals.append" "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" "$O/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"; do
  [ -f "$k" ] || continue
  sed -i '/^XftAntialias=true$/d; /^XftHintStyle=hintslight$/d; /^XftSubPixel=none$/d' "$k"
  if grep -q '^\[General\]$' "$k"; then
    awk 'BEGIN{done=0} /^\[General\]$/{print; if(!done){print "XftAntialias=true"; print "XftHintStyle=hintslight"; print "XftSubPixel=none"; done=1}; next} {print}' "$k" > "$k.tmp" && mv "$k.tmp" "$k"
  else
    printf '\n[General]\nXftAntialias=true\nXftHintStyle=hintslight\nXftSubPixel=none\n' >> "$k"
  fi
done

# 壁纸主题元数据自检（Plasma 5.27 需要 metadata.json 才可在 Image= 中按主题名引用）
grep -q '"KPlugin"' "$R/usr/share/wallpapers/qianyu/metadata.json" || echo "WARN: wallpaper metadata.json 缺少 KPlugin 字段"
echo "r16 apply done"