#!/bin/bash
# 把 overlay 中新的现代简约界面 + 驱动/打印模块 + 文档 同步进 rootfs（保留 rootfs 其余已有修复）
set -e
ROOTFS=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
echo "== apply ui/drivers overlay $(date) =="

# 1) 壁纸：用新的浅色极简壁纸替换默认壁纸（保留旧版为深色备选）
cp -f "$OV/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper-light.png" "$ROOTFS/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png"
cp -f "$OV/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png" "$ROOTFS/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper-old.png"
cp -f "$OV/usr/share/wallpapers/qianyu/metadata.desktop" "$ROOTFS/usr/share/wallpapers/qianyu/metadata.desktop"
cp -f "$OV/usr/share/wallpapers/qianyu/metadata.json" "$ROOTFS/usr/share/wallpapers/qianyu/metadata.json" 2>/dev/null || true

# 2) 配色方案
install -d "$ROOTFS/usr/share/color-schemes"
install -m 644 "$OV/usr/share/color-schemes/qianyu.colors" "$ROOTFS/usr/share/color-schemes/qianyu.colors"

# 3) Look and Feel 主题包（defaults / layout / splash / metadata）
LNF_SRC="$OV/usr/share/plasma/look-and-feel/org.qianyu.win11"
LNF_DST="$ROOTFS/usr/share/plasma/look-and-feel/org.qianyu.win11"
install -d "$LNF_DST/contents/layouts" "$LNF_DST/contents/splash/images"
install -m 644 "$LNF_SRC/metadata.json" "$LNF_DST/metadata.json"
install -m 644 "$LNF_SRC/contents/defaults" "$LNF_DST/contents/defaults"
install -m 644 "$LNF_SRC/contents/layouts/org.kde.plasma.desktop-layout.js" "$LNF_DST/contents/layouts/org.kde.plasma.desktop-layout.js"
install -m 644 "$LNF_SRC/contents/splash/Splash.qml" "$LNF_DST/contents/splash/Splash.qml"
# 启动画面的旋转指示器沿用 Breeze 素材，标志用 qianyu logo
cp -f "$ROOTFS/usr/share/plasma/look-and-feel/org.kde.breeze.desktop/contents/splash/images/busywidget.svgz" "$LNF_DST/contents/splash/images/busywidget.svgz" 2>/dev/null || true
cp -f "$OV/usr/share/icons/hicolor/scalable/apps/qianyu.svg" "$LNF_DST/contents/splash/images/qianyu.svg"

# 4) 用户默认配置（/etc/skel，新用户/live 用户都会拿到）
install -d "$ROOTFS/etc/skel/.config"
install -m 644 "$OV/etc/skel/.config/kdeglobals" "$ROOTFS/etc/skel/.config/kdeglobals"
install -m 644 "$OV/etc/skel/.config/kwinrc" "$ROOTFS/etc/skel/.config/kwinrc"
# 桌面默认图标：仅 回收站 / Firefox 浏览器 / 文件管理器
rm -f "$ROOTFS/etc/skel/Desktop/qianyu-install.desktop" "$ROOTFS/etc/skel/Desktop/qianyu-manual.desktop"
install -d "$ROOTFS/etc/skel/Desktop"
for f in trash.desktop firefox.desktop dolphin.desktop; do
  install -m 755 "$OV/etc/skel/Desktop/$f" "$ROOTFS/etc/skel/Desktop/$f"
done

# 5) qianyu 模块 / 模板 / 清单 / 文档 / 命令
install -m 644 "$OV/etc/qianyu/AGENTS.md" "$ROOTFS/etc/qianyu/AGENTS.md"
install -m 644 "$OV/etc/qianyu/manifest.json" "$ROOTFS/etc/qianyu/manifest.json"
install -d "$ROOTFS/etc/qianyu/modules" "$ROOTFS/etc/qianyu/templates"
for f in 10-password-policy.sh 50-desktop-theme.sh 60-envvars.sh 70-docs.sh 80-drivers.sh 85-printing.sh; do
  install -m 755 "$OV/etc/qianyu/modules/$f" "$ROOTFS/etc/qianyu/modules/$f"
done
install -m 644 "$OV/etc/qianyu/templates/kdeglobals.append" "$ROOTFS/etc/qianyu/templates/kdeglobals.append"
install -m 644 "$OV/etc/qianyu/templates/kwinrc.append" "$ROOTFS/etc/qianyu/templates/kwinrc.append"
# 旧版静态面板模板会覆盖 layout.js 的新布局，移除之
rm -f "$ROOTFS/etc/qianyu/templates/plasma-org.kde.plasma.desktop-appletsrc"
install -m 755 "$OV/usr/bin/qianyu" "$ROOTFS/usr/bin/qianyu"
install -m 755 "$OV/usr/lib/qianyu/qianyu-firstlogin.sh" "$ROOTFS/usr/lib/qianyu/qianyu-firstlogin.sh"
for d in SYSTEM TUTORIAL MODULES AGENT-GUIDE; do
  install -m 644 "$OV/usr/share/qianyu/docs/$d.md" "$ROOTFS/usr/share/qianyu/docs/$d.md"
done

# 6) 校验 JSON 合法性
chroot "$ROOTFS" /usr/bin/python3 -c "import json;json.load(open('/etc/qianyu/manifest.json'));print('MANIFEST_JSON_OK')"

# 7) 修正可能被覆盖的权限
chmod 755 "$ROOTFS/etc/qianyu/modules/"*.sh "$ROOTFS/usr/bin/qianyu" "$ROOTFS/usr/lib/qianyu/"*.sh
echo "== overlay apply done =="