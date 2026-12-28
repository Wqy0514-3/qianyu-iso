# DESCRIPTION: 环境变量支持（用户级 ~/.config/environment.d/qianyu.conf + 系统级 /etc/environment.d/90-qianyu.conf）
# 模块：60-envvars.sh —— 通过 qianyu env set 管理
set -u
USER_ENV_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"

case "${1:-status}" in
  apply)
    mkdir -p "$USER_ENV_DIR" /etc/environment.d
    touch "$USER_ENV_DIR/qianyu.conf"
    # 默认示例变量（仅首次创建）
    if ! grep -q '^QIANYU_HOME=' "$USER_ENV_DIR/qianyu.conf"; then
      printf 'QIANYU_HOME=/usr/share/qianyu\nQIANYU_WEBSITE=https://qy69.cn\n' >> "$USER_ENV_DIR/qianyu.conf"
    fi
    echo "环境变量模块已就绪：qianyu env set KEY VALUE 添加，qianyu env list 查看（支持 systemd environment.d）。" ;;
  status)
    echo "已启用：用户级 $USER_ENV_DIR/qianyu.conf ($( [ -f "$USER_ENV_DIR/qianyu.conf" ] && wc -l < "$USER_ENV_DIR/qianyu.conf" || echo 0) 行)，系统级 /etc/environment.d/90-qianyu.conf" ;;
  *) echo "用法: $0 apply|status" ;;
esac