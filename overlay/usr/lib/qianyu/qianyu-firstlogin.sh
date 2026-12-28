#!/bin/bash
# qianyu 首次登录脚本（每个用户仅运行一次）：应用 Win11 风格主题与默认环境
# 注意：/etc/skel 中的配置在首次登录前已复制到用户主目录，本脚本负责在桌面会话内刷新壁纸/配色/输入法
set -u
MARK="$HOME/.config/qianyu-firstlogin.done"
[ -f "$MARK" ] && exit 0
mkdir -p "$(dirname "$MARK")"

# 1) 桌面模板：若用户尚未生成/被改写为其他布局则补写默认模板（任务栏居中悬浮）
TPL=/etc/qianyu/templates
CFG="$HOME/.config"
if [ -f "$TPL/kdeglobals.append" ] && ! grep -q 'org.qianyu.win11' "$CFG/kdeglobals" 2>/dev/null; then
  cat "$TPL/kdeglobals.append" >> "$CFG/kdeglobals"
fi
if [ -f "$TPL/plasma-org.kde.plasma.desktop-appletsrc" ] && [ ! -f "$CFG/plasma-org.kde.plasma.desktop-appletsrc" ]; then
  cp -f "$TPL/plasma-org.kde.plasma.desktop-appletsrc" "$CFG/plasma-org.kde.plasma.desktop-appletsrc"
fi

# 2) 壁纸与配色（在 Plasma 会话内生效；Look&Feel 布局已由 Plasma 首次启动自动应用，这里不重置，避免丢失悬浮任务栏）
if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
  plasma-apply-wallpaperimage /usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png >/dev/null 2>&1 || true
fi
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme qianyu >/dev/null 2>&1 || true
fi

# 3) 输入法：Fcitx5 开机自启（若未随环境变量启动则拉起）
if command -v fcitx5 >/dev/null 2>&1 && ! pgrep -u "$USER" -x fcitx5 >/dev/null 2>&1; then
  (nohup fcitx5 -d >/dev/null 2>&1 &) || true
fi

# 4) 环境变量默认示例（仅当不存在时）
if [ ! -f "$CFG/environment.d/qianyu.conf" ]; then
  mkdir -p "$CFG/environment.d"
  printf 'QIANYU_HOME=/usr/share/qianyu\nQIANYU_WEBSITE=https://qy69.cn\n' > "$CFG/environment.d/qianyu.conf"
fi

# 4.5) 中文欢迎气泡（仅首次登录一次，不弹窗、不打扰；带品牌图标）
if command -v notify-send >/dev/null 2>&1; then
  (sleep 4; notify-send -a "qianyu" -i /usr/share/icons/hicolor/scalable/apps/qianyu.svg -t 9000 \
    "欢迎使用 qianyu 1.1 LTS" "蒙阴乾羽网络科技有限公司 · qy@qycn.cc · qy69.cn
按 Super 键可搜索应用；无需登录密码即可使用。") >/dev/null 2>&1 &
fi

# 5) 标记完成，关闭自动删除本入口（保留脚本便于手动执行）
date '+%F %T' > "$MARK"
rm -f "$CFG/autostart/qianyu-firstlogin.desktop" 2>/dev/null || true
exit 0