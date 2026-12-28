#!/bin/bash
# qianyu 首次启动初始化脚本（幂等，仅首次运行）
# 由 systemd 服务 qianyu-firstboot.service 调用
set -u
STATE=/var/lib/qianyu
mkdir -p "$STATE"
LOG=/var/log/qianyu-firstboot.log
exec >>"$LOG" 2>&1
echo "=== qianyu firstboot $(date '+%F %T') ==="

# 1) 加载 Waydroid 所需的 binder 内核模块
modprobe binder_linux 2>/dev/null || true

# 1.5) Waydroid 安卓环境：用系统已内置的离线镜像自动初始化（无需联网）
if command -v waydroid >/dev/null 2>&1 && [ ! -f /var/lib/waydroid/waydroid.cfg ]; then
  if [ -f /usr/share/waydroid-extra/images/system.img ] && [ -f /usr/share/waydroid-extra/images/vendor.img ]; then
    echo "initializing Waydroid from built-in offline images..."
    timeout 180 waydroid init -s VANILLA
    echo "waydroid init rc=$?"
  else
    echo "builtin waydroid images not found, skip auto init"
  fi
fi
if command -v systemctl >/dev/null 2>&1; then
  systemctl enable waydroid-container >/dev/null 2>&1 || true
fi

# 2) 定位主用户（uid 1000）
U="$(getent passwd | awk -F: '$3==1000 {print $1; exit}')"
[ -n "${U:-}" ] || U="$(getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1; exit}')"
if [ -n "${U:-}" ]; then
  H="$(getent passwd "$U" | cut -d: -f6)"
  echo "primary user: $U ($H)"
  if [ "$U" = "ubuntu" ]; then
    echo "live session detected (user=ubuntu): keep casper autologin untouched"
  else
    # 已安装系统：配置自动登录（不强制开机输入密码；可用 qianyu password-policy strict 关闭）
    if grep -q 'QIANYU_PASSWORD_POLICY="strict"' /etc/qianyu/policy.conf 2>/dev/null; then
      rm -f /etc/sddm.conf.d/20-qianyu-autologin.conf /etc/sddm.conf.d/10-qianyu-autologin.conf
    else
      mkdir -p /etc/sddm.conf.d
      cat > /etc/sddm.conf.d/20-qianyu-autologin.conf <<EOF
[Autologin]
User=$U
Session=plasma.desktop
Relogin=false
EOF
    fi
  fi
  # 补齐 skel 文件到用户主目录（不覆盖已有文件）
  if [ -d "$H" ] && [ -d /etc/skel ]; then
    (cd /etc/skel && find . \( -type f -o -type l \)) | while read -r rel; do
      rel="${rel#./}"
      if [ ! -e "$H/$rel" ] && [ ! -L "$H/$rel" ]; then
        mkdir -p "$H/$(dirname "$rel")"
        cp -a "/etc/skel/$rel" "$H/$rel"
        chown -R "$U:$U" "$H/$(dirname "$rel")" 2>/dev/null || true
      fi
    done
  fi
fi

# 3) 应用非桌面模块
for m in 60-envvars.sh 70-docs.sh 20-input-method.sh; do
  [ -f "/etc/qianyu/modules/$m" ] && bash "/etc/qianyu/modules/$m" apply || true
done

# 4) 写入初始化标记
date '+%F %T' > "$STATE/.initialized"
echo "=== qianyu firstboot done ==="