# DESCRIPTION: 现代可爱简约桌面主题（马卡龙粉紫配色 + 圆角窗口 + 居中悬浮圆角任务栏 + 玫瑰粉强调色）
# 模块：50-desktop-theme.sh —— 应用/重置 KDE Plasma 的现代简约外观
set -u
TARGET_UID="${SUDO_UID:-$(id -u)}"
TARGET_USER="$(id -un "$TARGET_UID" 2>/dev/null || id -un)"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
[ -n "${TARGET_HOME:-}" ] || TARGET_HOME="$HOME"
CFG="$TARGET_HOME/.config"
TPL="/etc/qianyu/templates"

case "${1:-status}" in
  apply)
    mkdir -p "$CFG/autostart" "$CFG/plasma-workspace/env" 2>/dev/null || true
    # 1. 全局外观：按优先级写入 kdeglobals
    if [ -f "$TPL/kdeglobals.append" ]; then
      touch "$CFG/kdeglobals"
      sed -i '/^\[qianyu-win11\]$/d' "$CFG/kdeglobals"
      cat "$TPL/kdeglobals.append" >> "$CFG/kdeglobals"
    fi
    # 2. 窗口装饰（Breeze 细标题栏 + 毛玻璃模糊）
    if [ -f "$TPL/kwinrc.append" ]; then
      touch "$CFG/kwinrc"
      cat "$TPL/kwinrc.append" >> "$CFG/kwinrc"
    fi
    # 3. 桌面壁纸与配色（在桌面会话内执行，静默）
    if [ -f /usr/bin/plasma-apply-wallpaperimage ]; then
      plasma-apply-wallpaperimage /usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png >/dev/null 2>&1 || true
    fi
    if [ -f /usr/bin/plasma-apply-colorscheme ]; then
      plasma-apply-colorscheme qianyu >/dev/null 2>&1 || true
    fi
    if [ -f /usr/bin/plasma-apply-lookandfeel ]; then
      plasma-apply-lookandfeel -a org.qianyu.win11 >/dev/null 2>&1 || true
    fi
    chown -R "$TARGET_UID:$TARGET_UID" "$CFG" 2>/dev/null || true
    echo "现代可爱简约主题已应用到用户 $TARGET_USER（配色 qianyu + 圆角窗口 + 悬浮居中任务栏 + 马卡龙云朵壁纸）。重新登录后完全生效。" ;;
  status)
    if [ -f /usr/share/plasma/look-and-feel/org.qianyu.win11/metadata.json ] && [ -f /usr/share/color-schemes/qianyu.colors ]; then
      echo "已启用：现代可爱简约主题 org.qianyu.win11 + 配色 qianyu（$TARGET_USER）"
    else
      echo "未安装"
    fi ;;
  *) echo "用法: $0 apply|status" ;;
esac