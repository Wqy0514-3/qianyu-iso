#!/bin/bash
D=/root/qianyu-build/rootfs/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults
cat > "$D" <<'EOF'
[kdeglobals][KDE]
LookAndFeelPackage=org.qianyu.win11
widgetStyle=Breeze
SingleClick=false

[kdeglobals][General]
ColorScheme=BreezeDark

[kdeglobals][Icons]
Theme=breeze-dark

[plasmarc][Theme]
name=default

[Wallpaper]
Image=qianyu
defaultWallpaperTheme=qianyu

[kcminputrc][Mouse]
cursorTheme=breeze_cursors

[kwinrc][WindowSwitcher]
LayoutName=org.kde.breeze.desktop

[kwinrc][DesktopSwitcher]
LayoutName=org.kde.breeze.desktop

[kwinrc][org.kde.kdecoration2]
library=org.kde.breeze
theme=Breeze

[KSplash]
Theme=org.kde.Breeze
EOF
head -8 "$D"
echo DEFAULTS_OK