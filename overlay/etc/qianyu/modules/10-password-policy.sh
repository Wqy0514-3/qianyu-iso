# DESCRIPTION: 密码策略（open=日常操作不强制输入密码；strict=遵循系统默认密码验证）
# 模块：10-password-policy.sh —— 用户可自主选择，系统不强制开机/日常操作必须输入密码
set -u
CONF=/etc/qianyu/qianyu.conf
SUDOERS=/etc/sudoers.d/90-qianyu-nopasswd
POLKIT=/etc/polkit-1/rules.d/49-qianyu-nopasswd.rules
AUTOLOGIN=/etc/sddm.conf.d/20-qianyu-autologin.conf

apply_open() {
  [ "$(id -u)" -eq 0 ] || { echo "需要 root 权限：sudo qianyu password-policy open" >&2; exit 1; }
  mkdir -p /etc/sudoers.d /etc/polkit-1/rules.d /etc/sddm.conf.d
  cat > "$SUDOERS" <<'EOF'
# qianyu: open 模式 —— sudo 组用户执行管理命令不强制输入密码
%sudo ALL=(ALL:ALL) NOPASSWD: ALL
EOF
  chmod 0440 "$SUDOERS"
  cat > "$POLKIT" <<'EOF'
// qianyu: open 模式 —— 本地活动会话中的 sudo 组用户执行特权操作（关机/重启/挂载/网络等）无需密码
polkit.addRule(function(action, subject) {
    if (subject.local && subject.active &&
        (subject.isInGroup("sudo") || subject.user === "root" || subject.user === "ubuntu" || subject.user === "kubuntu" || subject.user === "qianyu")) {
        return polkit.Result.YES;
    }
});
EOF
  chmod 0644 "$POLKIT"
  # 桌面自动登录：给 uid 1000 的普通用户
  local u
  u="$(getent passwd | awk -F: '$3==1000 {print $1; exit}')"
  if [ -n "${u:-}" ] && [ "$u" != "ubuntu" ]; then
    cat > "$AUTOLOGIN" <<EOF
[Autologin]
User=$u
Session=plasma.desktop
Relogin=false
EOF
  fi
  sed -i 's/^QIANYU_PASSWORD_POLICY=.*/QIANYU_PASSWORD_POLICY="open"/' "$CONF" 2>/dev/null || true
  echo "已切换为 open 模式：日常操作（sudo、关机、重启、安装软件、自动登录）不再强制输入密码。"
  echo "如需恢复密码验证：sudo qianyu password-policy strict"
}

apply_strict() {
  [ "$(id -u)" -eq 0 ] || { echo "需要 root 权限：sudo qianyu password-policy strict" >&2; exit 1; }
  rm -f "$SUDOERS" "$POLKIT" "$AUTOLOGIN"
  sed -i 's/^QIANYU_PASSWORD_POLICY=.*/QIANYU_PASSWORD_POLICY="strict"/' "$CONF" 2>/dev/null || true
  echo "已切换为 strict 模式：已恢复系统默认的密码验证（自动登录、免密 sudo、免密 polkit 已关闭）。"
}

case "${1:-status}" in
  open|apply) apply_open ;;
  strict|disable) apply_strict ;;
  status)
    # 以 profile 中的状态为准（普通用户可能无权限遍历 /etc/polkit-1/rules.d）
    if grep -q 'QIANYU_PASSWORD_POLICY="open"' /etc/qianyu/policy.conf 2>/dev/null; then
      echo "当前策略：open（日常操作不强制密码，可随时用 qianyu password-policy strict 恢复）"
    else
      echo "当前策略：strict（遵循系统默认密码验证，可用 qianyu password-policy open 关闭强制密码）"
    fi ;;
  *) echo "用法: $0 open|strict|status" ;;
esac