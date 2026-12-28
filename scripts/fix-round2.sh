#!/bin/bash
# 第二轮修复：目录权限、密码策略状态、桌面图标、欢迎向导、bash 提示、GRUB 字体/配置
set -e
R=/root/qianyu-build/rootfs
T=/root/qianyu-build/iso_tree

echo "[1] 修正目录权限（去掉 overlay 引入的 777）"
find "$R/etc" "$R/usr" -type d -perm -0002 -exec chmod go-w {} + 2>/dev/null || true
chmod 0755 "$R/etc" "$R/usr" "$R/usr/share" "$R/usr/bin" "$R/usr/lib" "$R/etc/xdg" "$R/etc/systemd" "$R/etc/systemd/system" "$R/etc/default" "$R/etc/polkit-1" "$R/etc/polkit-1/rules.d" "$R/etc/sudoers.d" "$R/etc/firefox" "$R/usr/lib/qianyu"
chmod 0440 "$R/etc/sudoers.d/90-qianyu-nopasswd"
chmod 0644 "$R/etc/polkit-1/rules.d/49-qianyu-nopasswd.rules"

echo "[2] 密码策略状态改为读取 policy.conf"
python_fix() { :; }
perl -0pi -e 's/  status\)\n    if \[ -f "\$SUDOERS" \] && \[ -f "\$POLKIT" \]; then\n      echo "当前策略：open（日常操作不强制密码，可随时用 qianyu password-policy strict 恢复）"\n    else\n      echo "当前策略：strict（遵循系统默认密码验证，可用 qianyu password-policy open 关闭强制密码）"\n    fi ;;/  status)\n    if grep -q "QIANYU_PASSWORD_POLICY=\\"open\\"" \/etc\/qianyu\/policy.conf 2>\/dev\/null; then\n      echo "当前策略：open（日常操作不强制密码，可随时用 qianyu password-policy strict 恢复）"\n    else\n      echo "当前策略：strict（遵循系统默认密码验证，可用 qianyu password-policy open 关闭强制密码）"\n    fi ;;/' "$R/etc/qianyu/modules/10-password-policy.sh"
grep -n "QIANYU_PASSWORD_POLICY" "$R/etc/qianyu/modules/10-password-policy.sh" | head -5

echo "[3] 桌面图标：移除 Kubuntu 安装图标源，中文安装入口，图标加可执行位"
rm -f "$R/usr/share/applications/kubuntu-calamares.desktop" "$R/usr/share/applications/calamares-launch-oem.desktop"
cat > "$R/usr/share/applications/calamares.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Version=1.0
Name=安装 qianyu 到硬盘
Name[en]=Install qianyu
GenericName=系统安装程序
Comment=启动 qianyu 安装器（Calamares），将系统安装到本机硬盘
Exec=sudo -E /usr/bin/calamares-launch-normal
Icon=qianyu
Terminal=false
StartupNotify=true
Categories=Qt;System;
Keywords=install;qianyu;calamares;安装;系统;
EOF
chmod 0755 "$R/etc/skel/Desktop/"*.desktop 2>/dev/null || true
ls -la "$R/etc/skel/Desktop/"

echo "[4] 关闭 KDE 欢迎向导自启动"
rm -f "$R/etc/xdg/autostart/org.kde.plasma-welcome.desktop"

echo "[5] bash 的 sudo 提示中文化"
if [ -f "$R/etc/bash.bashrc" ] && grep -q 'sudo_as_admin_successful' "$R/etc/bash.bashrc"; then
  perl -0pi -e 's/To run a command as administrator \(user "root"\), use "sudo <command>"\./如需以管理员（root 用户）身份执行命令，请使用 “sudo <命令>”。/g; s/See "man sudo_root" for details\./详情请参阅 “man sudo_root”。/g' "$R/etc/bash.bashrc"
  grep -n "sudo_root\|管理员" "$R/etc/bash.bashrc" | head -5
fi

echo "[6] GRUB：安装系统的 unicode.pf2 使用含中文子集版本；发行版名 qianyu"
cp -f "$T/boot/grub/fonts/unicode.pf2" "$R/usr/share/grub/unicode.pf2"
if [ -f "$R/etc/default/grub" ]; then
  sed -i 's/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR="qianyu"/' "$R/etc/default/grub" || true
  grep -q '^GRUB_DISTRIBUTOR=' "$R/etc/default/grub" || echo 'GRUB_DISTRIBUTOR="qianyu"' >> "$R/etc/default/grub"
  grep -n 'GRUB_DISTRIBUTOR' "$R/etc/default/grub"
fi
ls -la "$R/usr/share/grub/unicode.pf2"
echo ROUND2_OK