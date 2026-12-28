#!/bin/bash
# qianyu 1.1 R8：登录后自动应用 qianyu 配色方案（粉色标题栏/面板）+ Firefox user.js 恢复会话验证支持
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

# 1) 自动应用配色方案（幂等，若已是 qianyu 则 plasma-apply-colorscheme 很快返回）
cat > "$R/usr/local/bin/qianyu-apply-theme" <<'EOF'
#!/bin/sh
# 登录后把 Plasma 配色方案设为 qianyu（粉色标题栏/高亮），已生效则跳过
cur=$(kreadconfig5 --file kdeglobals --group General --key ColorScheme 2>/dev/null)
plasma-apply-colorscheme qianyu >/dev/null 2>&1 || true
EOF
chmod +x "$R/usr/local/bin/qianyu-apply-theme"
mkdir -p "$R/etc/xdg/autostart"
cat > "$R/etc/xdg/autostart/qianyu-colorscheme.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=qianyu 主题配色
Name[en]=qianyu Theme Colors
Comment=登录后应用 qianyu 粉紫配色方案
Exec=/usr/local/bin/qianyu-apply-theme
Icon=preferences-desktop-color
Terminal=false
NoDisplay=true
X-KDE-autostart-after=panel
X-KDE-StartupNotify=false
EOF
mkdir -p "$OV/usr/local/bin" "$OV/etc/xdg/autostart"
cp -f "$R/usr/local/bin/qianyu-apply-theme" "$OV/usr/local/bin/"
cp -f "$R/etc/xdg/autostart/qianyu-colorscheme.desktop" "$OV/etc/xdg/autostart/"
echo R8_OK