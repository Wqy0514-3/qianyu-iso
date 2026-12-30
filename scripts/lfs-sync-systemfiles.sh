#!/bin/bash
# 把 workspace\system-files 里的 qianyu 系统文件同步进 $LFS（并去 CRLF）
set -eu
SRC=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/system-files
LFS=/root/qianyu-lfs/lfs
cp -a "$SRC"/. "$LFS"/
find "$LFS/usr/share/qianyu" "$LFS/etc/qianyu" -type f -exec sed -i 's/\r$//' {} + 2>/dev/null || true
for f in "$LFS/usr/bin/qianyu"*; do
  [ -f "$f" ] || continue
  # 自研 Rust 二进制（ELF）只赋权，不做换行转换，避免破坏可执行文件
  if head -c 4 "$f" | grep -q ELF; then chmod 755 "$f"; continue; fi
  sed -i 's/\r$//' "$f"; chmod 755 "$f"
done
# 桌面配置/主题（去 CRLF；autostart 需可执行）
for f in "$LFS/etc/xdg/labwc/rc.xml" "$LFS/etc/xdg/labwc/menu.xml" "$LFS/etc/xdg/labwc/autostart" \
         "$LFS/etc/xdg/fcitx5/config" "$LFS/etc/xdg/fcitx5/profile" "$LFS/etc/xdg/fcitx5/conf/classicui.conf" \
         "$LFS/usr/share/themes/qianyu/openbox-3/themerc"; do
  [ -f "$f" ] && sed -i 's/\r$//' "$f"
done
chmod 755 "$LFS/etc/xdg/labwc/autostart" 2>/dev/null || true
chmod 644 "$LFS/etc/xdg/labwc/rc.xml" "$LFS/etc/xdg/labwc/menu.xml" "$LFS/etc/xdg/fcitx5/config" "$LFS/etc/xdg/fcitx5/profile" "$LFS/etc/xdg/fcitx5/conf/classicui.conf" "$LFS/usr/share/themes/qianyu/openbox-3/themerc" 2>/dev/null || true
# 系统标识文件（去 CRLF，统一显示 qianyu OS 1.0.0）
for f in "$LFS/etc/os-release" "$LFS/etc/lsb-release" "$LFS/etc/issue" "$LFS/etc/motd" \
         "$LFS/etc/qianyu-release" "$LFS/etc/qianyu-version"; do
  [ -f "$f" ] && sed -i 's/\r$//' "$f" && chmod 644 "$f"
done
[ -f "$LFS/etc/issue" ] && cp -f "$LFS/etc/issue" "$LFS/etc/issue.tty" && chmod 644 "$LFS/etc/issue.tty" || true
# 规划模块占位（未启用）
mkmod() { # 名称 描述
  local d="$LFS/etc/qianyu/modules/$1"
  mkdir -p "$d"
  printf 'NAME=%s\nDESC=%s\nVERSION=1.0.0\n' "$1" "$2" > "$d/meta"
}
mkmod desktop "中文桌面环境与现代简约主题"
mkmod browser "Firefox 火狐浏览器（中文搜索主页）"
mkmod input "开源中文输入法"
mkmod android "Waydroid 安卓应用环境（双击 APK 安装）"
mkmod wine "Wine Windows 兼容层（双击 EXE 安装）"
mkmod deb "DEB 软件包安装支持"
mkmod env "环境变量管理"
mkmod docs "系统介绍与使用教程"
# 文档也放一份到模块里方便 agent 定位
mkdir -p "$LFS/var/log/qianyu"
echo "system-files 同步完成"
ls -l "$LFS/usr/bin/qianyu"* "$LFS/usr/share/qianyu/docs/"