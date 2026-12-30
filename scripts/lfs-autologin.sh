#!/bin/bash
# qianyu：免密码自动登录 + root 无密码 + 首次欢迎提示（文本控制台）
set -eu
LFS=/root/qianyu-lfs/lfs
mkdir -p "$LFS/etc/systemd/system/getty@tty1.service.d"
cat > "$LFS/etc/systemd/system/getty@tty1.service.d/autologin.conf" << "EOF"
# qianyu：不强制输入密码，tty1 自动登录
[Service]
ExecStart=
ExecStart=-/usr/sbin/agetty --autologin root --noclear %I $TERM
EOF
# root 不设密码（shadow 第二字段留空）
if grep -q '^root:[^:]*:' "$LFS/etc/shadow"; then
  sed -i 's/^root:[^:]*:/root::/' "$LFS/etc/shadow"
fi
cat > "$LFS/root/.bash_profile" << "EOF"
# qianyu OS 1.0.0 欢迎信息（仅 tty 控制台）
if [ "$TERM" = "linux" ] && [ -z "$QIANYU_WELCOME_SHOWN" ]; then
  export QIANYU_WELCOME_SHOWN=1
  clear
  printf '\n'
  if [ -e /sys/class/graphics/fb0 ] && [ -r /usr/share/qianyu/console-cjk-ok ]; then
    # 帧缓冲控制台（已加载中文字体）显示中文欢迎
    printf '   \033[1;36m qianyu OS 1.0.0 \033[0m  现代 · 简约 · 开箱即用\n'
    printf '\n'
    printf '  系统状态：%s\n' "$(systemctl is-system-running 2>/dev/null || true)"
    printf '  内核版本：%s\n' "$(uname -r)"
    printf '  网络地址：%s\n' "$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $2": "$4}' | paste -sd' ' -)"
    printf '  公司信息：蒙阴乾羽网络科技有限公司 · qy69.cn · qy@qycn.cc\n'
    printf '\n'
    printf '  输入 \033[1;32mqianyu-help\033[0m 查看使用教程；输入 \033[1;32mqianyu-status\033[0m 查看系统自检。\n'
  else
    # VGA 文本模式无法显示汉字，先用 ASCII 简洁横幅（图形桌面与系统文档均为中文）
    printf '   \033[1;36mqianyu OS 1.0.0\033[0m\n'
    printf '   qy69.cn  |  qy@qycn.cc\n\n'
    printf '   kernel : %s\n' "$(uname -r)"
    printf '   status : %s\n' "$(systemctl is-system-running 2>/dev/null || true)"
    printf '   help   : qianyu-help (docs: /usr/share/qianyu/docs)\n'
  fi
  printf '\n'
fi
if [ -r /etc/profile ]; then . /etc/profile; fi
# 图形桌面：tty1 自动登录后进入 qianyu 桌面（有显卡设备且未设置 QIANYU_SAFE_CONSOLE 时）
if [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && [ -z "$QIANYU_DESKTOP_STARTED" ] && [ -z "$QIANYU_SAFE_CONSOLE" ] \
   && [ -x /usr/bin/qianyu-session ] && [ -e /dev/dri/card0 ]; then
  export QIANYU_DESKTOP_STARTED=1
  /usr/bin/qianyu-session || true
  clear
  printf '\n   qianyu 桌面会话已退出，当前为控制台。输入 qianyu-session 可重新进入桌面。\n\n'
fi
EOF
echo "autologin configured"