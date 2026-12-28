#!/bin/bash
# qianyu 桌面应用快捷方式统一入口（兜底实现；若存在 Rust 版 /usr/lib/qianyu/bin/qianyu-shortcut 则由 Rust 版处理）
set -u
field_of() { sed -n "s/^$2=//p" "$1" | head -1; }
t="$(field_of "$2" X-Qianyu-Type)"
case "${1:-}" in
  open)
    case "$t" in
      apk) exec /usr/bin/qianyu-waydroid-run "$(field_of "$2" X-Qianyu-Android-Package)" ;;
      exe) exec bash /etc/qianyu/modules/30-wine-exe.sh launch "$2" ;;
      *) echo "不是 qianyu 应用快捷方式：$2" >&2; exit 1 ;;
    esac ;;
  uninstall)
    case "$t" in
      apk) exec bash /etc/qianyu/modules/40-waydroid-apk.sh uninstall "$2" ;;
      exe) exec bash /etc/qianyu/modules/30-wine-exe.sh uninstall "$2" ;;
      *) echo "不是 qianyu 应用快捷方式：$2" >&2; exit 1 ;;
    esac ;;
  permissions)
    if [ "$t" = "apk" ]; then exec bash /etc/qianyu/modules/40-waydroid-apk.sh permissions "$2"; fi
    kdialog --title "权限管理" --msgbox "「$(field_of "$2" Name)」是 Windows（Wine）程序，没有安卓权限设置。" 2>/dev/null || echo "Windows 程序没有安卓权限设置"; exit 0 ;;
  dir)
    if [ "$t" = "exe" ]; then exec bash /etc/qianyu/modules/30-wine-exe.sh dir "$2"; fi
    kdialog --title "安装位置" --msgbox "安卓应用安装在 Waydroid 安卓环境中，不直接暴露文件路径。" 2>/dev/null || echo "安卓应用安装在 Waydroid 安卓环境中"; exit 0 ;;
  type) echo "$t" ;;
  *) echo "用法: qianyu shortcut open|uninstall|permissions|dir|type <桌面快捷方式>" ;;
esac
