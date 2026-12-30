#!/bin/bash
# qianyu LFS 阶段 4 收尾：第 9 章 systemd 基础配置（chroot 内执行）
# 全部以 qianyu / 蒙阴乾羽网络科技有限公司 为主体，不出现 Ubuntu / LFS 字样
set -u
export PATH=/usr/bin:/usr/sbin
export LC_ALL=POSIX
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }

log "===== 第9章 qianyu 基础配置开始 $(date) ====="

# ---------- 9.2 网络 ----------
mkdir -p /etc/systemd/network
cat > /etc/systemd/network/10-qianyu-dhcp.network << "EOF"
# qianyu 默认网络配置：有线/无线全部自动获取 IP（DHCP）
[Match]
Name=en* eth* wl* ww*

[Network]
DHCP=yes

[DHCPv4]
UseDomains=true
EOF
ln -sfv /dev/null /etc/systemd/network/99-default.link >> "$LOG" 2>&1
ln -sfv /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf >> "$LOG" 2>&1
systemctl enable systemd-networkd systemd-resolved >> "$LOG" 2>&1
systemctl disable systemd-networkd-wait-online >> "$LOG" 2>&1
# 不向外部时间服务器发数据：关闭网络校时
systemctl disable systemd-timesyncd >> "$LOG" 2>&1
rm -f /etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service

# ---------- 9.2.3 主机名 ----------
echo "qianyu" > /etc/hostname

# ---------- 9.2.4 /etc/hosts ----------
cat > /etc/hosts << "EOF"
# Begin /etc/hosts
127.0.0.1  localhost.localdomain localhost qianyu
127.0.1.1  qianyu
::1        localhost ip6-localhost ip6-loopback
ff02::1    ip6-allnodes
ff02::2    ip6-allrouters
# End /etc/hosts
EOF

# ---------- 9.5 时钟 ----------
cat > /etc/adjtime << "EOF"
0.0 0 0.0
0
UTC
EOF
ln -sfv /usr/share/zoneinfo/Asia/Shanghai /etc/localtime >> "$LOG" 2>&1
echo "Asia/Shanghai" > /etc/timezone

# ---------- 9.6 控制台 ----------
cat > /etc/vconsole.conf << "EOF"
KEYMAP=us
FONT=Lat2-Terminus16
EOF

# ---------- 9.7 语言环境（默认中文） ----------
cat > /etc/locale.conf << "EOF"
LANG=zh_CN.UTF-8
LC_MESSAGES=zh_CN.UTF-8
LC_TIME=zh_CN.UTF-8
LC_PAPER=zh_CN.UTF-8
LC_NAME=zh_CN.UTF-8
LC_ADDRESS=zh_CN.UTF-8
LC_TELEPHONE=zh_CN.UTF-8
LC_MEASUREMENT=zh_CN.UTF-8
EOF

cat > /etc/profile << "EOF"
# Begin /etc/profile  (qianyu)
# 语言环境
if [ -r /etc/locale.conf ]; then
  . /etc/locale.conf
  export LANG LC_MESSAGES LC_TIME LC_PAPER LC_NAME LC_ADDRESS LC_TELEPHONE LC_MEASUREMENT
fi

# qianyu 环境变量：/etc/qianyu/env.d/*.sh 与 ~/.qianyu/env.sh 都会被加载
if [ -d /etc/qianyu/env.d ]; then
  for __e in /etc/qianyu/env.d/*.sh; do
    [ -r "$__e" ] && . "$__e"
  done
  unset __e
fi
if [ -r "$HOME/.qianyu/env.sh" ]; then
  . "$HOME/.qianyu/env.sh"
fi

# 默认 PATH 追加用户本地目录
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) PATH="$PATH:$HOME/.local/bin" ;;
esac
export PATH

# 中文友好的提示符
if [ "$(id -u)" -eq 0 ]; then
  PS1='\[\e[1;36m\]root@qianyu\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]# '
else
  PS1='\[\e[1;32m\]\u@qianyu\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]$ '
fi
# End /etc/profile
EOF

mkdir -p /etc/qianyu/env.d /etc/qianyu/modules /etc/skel/.qianyu
cat > /etc/qianyu/env.d/README.txt << "EOF"
qianyu 环境变量目录
====================
在本目录放置任意 名称.sh 文件，写入 export 变量=值 即可为所有用户生效。
示例：/etc/qianyu/env.d/my.sh
  export HTTP_PROXY=http://127.0.0.1:7890
也可在 ~/.qianyu/env.sh 中写个人环境变量。
图形界面下可用「系统设置 → qianyu 环境变量」或命令 qianyu-env 管理。
EOF
cat > /etc/environment << "EOF"
LANG=zh_CN.UTF-8
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
EOF

# ---------- 9.8 inputrc ----------
cat > /etc/inputrc << "EOF"
# Begin /etc/inputrc  (qianyu)
set horizontal-scroll-mode Off
set meta-flag On
set input-meta On
set convert-meta Off
set output-meta On
set bell-style none
"\eOd": backward-word
"\eOc": forward-word
"\e[1~": beginning-of-line
"\e[4~": end-of-line
"\e[5~": beginning-of-history
"\e[6~": end-of-history
"\e[3~": delete-char
"\e[2~": quoted-insert
"\eOH": beginning-of-line
"\eOF": end-of-line
"\e[H": beginning-of-line
"\e[F": end-of-line
# End /etc/inputrc
EOF

# ---------- 9.9 shells ----------
cat > /etc/shells << "EOF"
# Begin /etc/shells
/bin/sh
/bin/bash
# End /etc/shells
EOF

# ---------- 9.10 systemd 细节 ----------
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/noclear.conf << "EOF"
[Service]
TTYVTDisallocate=no
EOF
ln -sfv /dev/null /etc/systemd/system/tmp.mount >> "$LOG" 2>&1
mkdir -p /etc/tmpfiles.d
cp /usr/lib/tmpfiles.d/tmp.conf /etc/tmpfiles.d/tmp.conf
mkdir -p /etc/systemd/coredump.conf.d
cat > /etc/systemd/coredump.conf.d/maxuse.conf << "EOF"
[Coredump]
MaxUse=5G
EOF

# ---------- qianyu 身份信息（仅此处及「开源软件」页列出开源组件；系统各处只显示 qianyu） ----------
cat > /etc/os-release << "EOF"
NAME="qianyu OS"
VERSION="1.0.0"
VERSION_ID="1.0.0"
ID=qianyu
ID_LIKE=linux
PRETTY_NAME="qianyu OS 1.0.0"
VERSION_CODENAME=qianyu
HOME_URL="https://qy69.cn"
SUPPORT_URL="mailto:qy@qycn.cc"
BUG_REPORT_URL="mailto:qy@qycn.cc"
DOCUMENTATION_URL="https://qy69.cn"
VENDOR_NAME="蒙阴乾羽网络科技有限公司"
VENDOR_EMAIL="qy@qycn.cc"
LOGO=qianyu
DEFAULT_HOSTNAME=qianyu
ANSI_COLOR="0;36"
EOF
cat > /etc/lsb-release << "EOF"
DISTRIB_ID=qianyu
DISTRIB_RELEASE=1.0.0
DISTRIB_CODENAME=qianyu
DISTRIB_DESCRIPTION="qianyu OS 1.0.0"
DISTRIB_VENDOR="蒙阴乾羽网络科技有限公司"
EOF
rm -f /etc/lfs-release /etc/lfs-version 2>/dev/null
cat > /etc/issue << "EOF"
qianyu OS 1.0.0 \n \l
EOF
cp -f /etc/issue /etc/issue.tty
cat > /etc/motd << "EOF"
欢迎使用 qianyu OS 1.0.0
蒙阴乾羽网络科技有限公司 · qy69.cn · qy@qycn.cc
输入 qianyu-help 查看使用教程。
EOF
cat > /etc/qianyu-release << "EOF"
NAME=qianyu OS
VERSION=1.0.0
VENDOR=蒙阴乾羽网络科技有限公司
EMAIL=qy@qycn.cc
WEBSITE=https://qy69.cn
EOF

# ---------- USB 模块顺序 ----------
mkdir -p /etc/modprobe.d
cat > /etc/modprobe.d/usb.conf << "EOF"
# Begin /etc/modprobe.d/usb.conf
install ohci_hcd /sbin/modprobe ehci_hcd ; /sbin/modprobe -i ohci_hcd ; true
install uhci_hcd /sbin/modprobe ehci_hcd ; /sbin/modprobe -i uhci_hcd ; true
# End /etc/modprobe.d/usb.conf
EOF

log "第9章 基础配置写入完成"
ls -l /etc/hostname /etc/hosts /etc/locale.conf /etc/profile /etc/os-release /etc/systemd/network/10-qianyu-dhcp.network >> "$LOG" 2>&1
log "===== 第9章 qianyu 基础配置完成 $(date) ====="