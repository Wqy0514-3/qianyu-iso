#!/bin/bash
# 在 qianyu rootfs chroot 内执行的软件安装与配置脚本
# （由 build-in-wsl.sh stage chroot 调用）
set -e
export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8
echo "== [qianyu chroot] start $(date) =="

# ---------- 1. 软件源切换为国内镜像（华为云） ----------
for f in /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list; do
  [ -f "$f" ] || continue
  sed -i -e 's|https\?://archive.ubuntu.com/ubuntu|http://repo.huaweicloud.com/ubuntu|g' \
         -e 's|https\?://security.ubuntu.com/ubuntu|http://repo.huaweicloud.com/ubuntu|g' \
         -e 's|https\?://cn.archive.ubuntu.com/ubuntu|http://repo.huaweicloud.com/ubuntu|g' "$f"
done
grep -rh '^URIs' /etc/apt/sources.list.d/ 2>/dev/null | sort -u || true

# ---------- 2. 启用 i386 架构（Wine 32 位所需） ----------
dpkg --add-architecture i386
apt-get update -o Acquire::Retries=3

try_install() {
  echo "---- try_install: $*"
  if ! apt-get install -y --no-install-recommends "$@" 2>&1 | tail -2; then
    echo "[warn] 可选包安装失败: $*"
  fi
}

# ---------- 3. 清理 snap，安装 Mozilla 官方 deb 版 Firefox ----------
echo "---- removing snap firefox / snapd"
apt-get purge -y snapd plasma-discover-backend-snap 2>&1 | tail -2 || true
rm -rf /snap /var/snap /var/lib/snapd /var/cache/snapd /usr/lib/snapd /root/snap /home/*/snap
mkdir -p /etc/apt/keyrings
wget -qO /etc/apt/keyrings/packages.mozilla.org.asc https://packages.mozilla.org/apt/repo-signing-key.gpg
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list
cat > /etc/apt/preferences.d/mozilla-firefox <<'EOF'
Package: firefox*
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
apt-get update -o Acquire::Retries=3
apt-get install -y firefox
firefox --version 2>/dev/null || true

# ---------- 4. 中文语言包、字体、KDE 中文翻译 ----------
try_install language-pack-zh-hans language-pack-kde-zh-hans language-pack-gnome-zh-hans fonts-noto-cjk fonts-noto-cjk-extra

# ---------- 5. 开源中文输入法：Fcitx5 + Rime + 拼音 ----------
try_install fcitx5 fcitx5-rime fcitx5-chinese-addons fcitx5-config-qt \
            fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 fcitx5-frontend-qt5 \
            fcitx5-module-wayland fcitx5-module-xorg im-config

# ---------- 6. Wine：运行轻量 Windows exe ----------
try_install wine wine64 wine32 wine-binfmt

# ---------- 7. Waydroid：运行 Android APK ----------
echo "---- installing waydroid"
mkdir -p /usr/share/keyrings
wget -qO /usr/share/keyrings/waydroid.gpg https://repo.waydro.id/waydroid.gpg
echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydro.id/ noble main" > /etc/apt/sources.list.d/waydroid.list
apt-get update -o Acquire::Retries=3 || true
try_install waydroid
# 嵌套 Wayland 合成器（在 X11 桌面中显示安卓界面所需）
try_install weston cage

# ---------- 8. binder 内核模块（Waydroid 依赖，Ubuntu 内核已自带） ----------
KVER="$(ls /lib/modules 2>/dev/null | head -1)"
echo "---- kernel in rootfs: $KVER"
find /lib/modules -name 'binder_linux*.ko*' | head -5 || true
if ! find /lib/modules -name 'binder_linux*.ko*' | grep -q .; then
  echo "---- binder_linux not found, installing linux-modules-extra for $KVER"
  apt-get install -y "linux-modules-extra-$KVER" || true
fi

# ---------- 9. 中文区域设置 ----------
try_install locales
locale-gen zh_CN.UTF-8 en_US.UTF-8 || true
update-locale LANG=zh_CN.UTF-8 LANGUAGE=zh_CN:zh || true

# ---------- 10. 其它工具 ----------
try_install bash-completion p7zip-full xdg-utils

# ---------- 11. Win11 风格外观包 org.qianyu.win11 ----------
echo "---- creating look-and-feel org.qianyu.win11"
LF=/usr/share/plasma/look-and-feel/org.qianyu.win11
rm -rf "$LF"
cp -a /usr/share/plasma/look-and-feel/org.kubuntu.desktop "$LF"
cat > "$LF/metadata.json" <<'EOF'
{
    "KPlugin": {
        "Authors": [{"Email": "qy@qycn.cc", "Name": "蒙阴乾羽网络科技有限公司"}],
        "Category": "",
        "Description": "qianyu Win11 风格桌面（深色、居中悬浮任务栏、圆角、乾羽蓝）",
        "Id": "org.qianyu.win11",
        "License": "GPLv2+",
        "Name": "qianyu Win11 风格",
        "ServiceTypes": ["Plasma/LookAndFeel"],
        "Version": "1.0",
        "Website": "https://qy69.cn"
    },
    "Keywords": "Desktop;Workspace;Appearance;Look and Feel;Logout;Lock;Suspend;Shutdown;Hibernate;",
    "X-Plasma-API": "5.0"
}
EOF
cat > "$LF/metadata.desktop" <<'EOF'
[Desktop Entry]
Name=qianyu Win11 风格
Comment=qianyu 定制 Win11 风格外观 · 蒙阴乾羽网络科技有限公司
Encoding=UTF-8
Type=Service
X-KDE-ServiceTypes=Plasma/LookAndFeel
X-KDE-PluginInfo-Author=蒙阴乾羽网络科技有限公司
X-KDE-PluginInfo-Email=qy@qycn.cc
X-KDE-PluginInfo-License=GPLv2+
X-KDE-PluginInfo-Name=org.qianyu.win11
X-KDE-PluginInfo-Version=1.0
X-KDE-PluginInfo-Website=https://qy69.cn
EOF
cat > "$LF/contents/defaults" <<'EOF'
[kdeglobals][KDE]
widgetStyle=Breeze
[kdeglobals][General]
ColorScheme=BreezeDark
[kdeglobals][Icons]
Theme=breeze-dark
[plasmarc][Theme]
name=default
[Wallpaper]
Image=/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png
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
mkdir -p "$LF/contents/layouts"
cat > "$LF/contents/layouts/org.kde.plasma.desktop-layout.js" <<'EOF'
// qianyu Win11 风格默认桌面布局：底部悬浮任务栏 + 居中任务栏图标（开始菜单/纯图标任务视图）
var panel = new Panel
panel.location = "bottom"
panel.height = 44
try { panel.floating = true } catch (e) {}

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.image';
}

var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["Shortcuts"]
kickoff.writeConfig("global", "Alt+F1")
kickoff.currentConfigGroup = ["Configuration/General"]
kickoff.writeConfig("icon", "qianyu")

panel.addWidget("org.kde.plasma.panelspacer")
panel.addWidget("org.kde.plasma.icontasks")
panel.addWidget("org.kde.plasma.panelspacer")
panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")
EOF
# 同步更新布局模板（供新建面板使用）
TP=/usr/share/plasma/layout-templates/org.qianyu.win11.defaultPanel
rm -rf "$TP"; mkdir -p "$TP/contents"
cp "$LF/contents/layouts/org.kde.plasma.desktop-layout.js" "$TP/contents/layout.js"
cat > "$TP/metadata.desktop" <<'EOF'
[Desktop Entry]
Name=qianyu Win11 风格默认面板
Comment=qianyu 居中悬浮任务栏
Encoding=UTF-8
Type=Service
X-KDE-ServiceTypes=Plasma/LayoutTemplate
X-Plasma-Shell=plasmashell
X-Plasma-ContainmentCategories=panel
X-Plasma-Layout-Script=contents/layout.js
X-KDE-PluginInfo-Author=蒙阴乾羽网络科技有限公司
X-KDE-PluginInfo-Email=qy@qycn.cc
X-KDE-PluginInfo-Name=org.qianyu.win11.defaultPanel
X-KDE-PluginInfo-Version=1.0
X-KDE-PluginInfo-License=GPLv2+
EOF

# ---------- 12. SDDM 登录界面品牌 ----------
QY_LOGO=/usr/share/icons/hicolor/scalable/apps/qianyu.svg
QY_WALL=/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png
if [ -f "$QY_LOGO" ] && [ -d /usr/share/sddm/themes/kubuntu ]; then
  cp -f "$QY_LOGO" /usr/share/sddm/themes/kubuntu/default-logo.svg
  sed -i -e "s|^background=.*|background=$QY_WALL|" \
         -e "s|^showlogo=.*|showlogo=shown|" \
         -e "s|^color=.*|color=#0078D4|" /usr/share/sddm/themes/kubuntu/theme.conf
fi
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/kubuntu_settings.conf <<EOF
[Theme]
background=$QY_WALL
EOF

# ---------- 13. Calamares 安装器品牌与行为 ----------
CB=/etc/calamares/branding/kubuntu
if [ -d "$CB" ]; then
  sed -i -e 's/^    productName:.*/    productName:         qianyu/' \
         -e 's/^    shortProductName:.*/    shortProductName:    qianyu/' \
         -e 's/^    version:.*/    version:             1.0 LTS/' \
         -e 's/^    shortVersion:.*/    shortVersion:        qianyu-1.0/' \
         -e 's/^    versionedName:.*/    versionedName:       qianyu/' \
         -e 's/^    shortVersionedName:.*/    shortVersionedName:  qianyu 1.0 LTS/' \
         -e 's/^    bootloaderEntryName:.*/    bootloaderEntryName: qianyu/' \
         -e 's|^    productUrl:.*|    productUrl:          https://qy69.cn/|' \
         -e 's|^    supportUrl:.*|    supportUrl:          https://qy69.cn/|' \
         -e 's/^componentName:.*/componentName: qianyu/' \
         -e '/^slideshow:/d' -e '/^slideshowAPI:/d' \
         -e 's|^    productLogo:.*|    productLogo:         "qianyu-logo.svg"|' \
         -e 's|^    productIcon:.*|    productIcon:         "qianyu-logo.svg"|' \
         -e 's|^    productWelcome:.*|    productWelcome:      "welcome.png"|' "$CB/branding.desc"
  [ -f "$QY_LOGO" ] && cp -f "$QY_LOGO" "$CB/qianyu-logo.svg"
  [ -f "$QY_WALL" ] && cp -f "$QY_WALL" "$CB/welcome.png"
  sed -i 's/^   SidebarBackground:.*/   SidebarBackground:    "#0b3a66"/' "$CB/branding.desc"
fi
# 安装后默认自动登录（用户可在系统中随时关闭强制密码）
sed -i 's/^doAutologin: false/doAutologin: true/' /etc/calamares/modules/users.conf 2>/dev/null || true
# 禁用 snap 可选组件（已移除 snapd）
cat > /etc/calamares/modules/pkgselect_snap_context.conf <<'EOF'
---
dontChroot: true
timeout: 60
"packages.elementButton":
    true: "true"
"packages.kritaButton":
    true: "true"
"packages.thunderbirdButton":
    true: "true"
EOF

# ---------- 14. 清理缓存，减小镜像 ----------
apt-get -y autoremove 2>&1 | tail -1 || true
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* /root/.wget-hsts /root/.config 2>/dev/null || true
rm -f /tmp/chroot-setup.sh
echo "== [qianyu chroot] done $(date) =="