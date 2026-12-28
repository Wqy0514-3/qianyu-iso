# qianyu: PATH 与文档环境变量
export QIANYU_HOME="${QIANYU_HOME:-/usr/share/qianyu}"
export QIANYU_DOCS="${QIANYU_DOCS:-$QIANYU_HOME/docs}"
export QIANYU_WEBSITE="${QIANYU_WEBSITE:-https://qy69.cn}"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$PATH:$HOME/.local/bin" ;; esac

# 载入用户通过 `qianyu env set` 设置的环境变量（与 systemd environment.d 同一份文件）
_qy_env="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d/qianyu.conf"
if [ -r "$_qy_env" ]; then
  while IFS='=' read -r _k _v; do
    case "$_k" in ''|\#*) continue ;; esac
    [ -n "${_k:-}" ] && export "$_k=$_v"
  done < "$_qy_env"
fi
unset _qy_env _k _v