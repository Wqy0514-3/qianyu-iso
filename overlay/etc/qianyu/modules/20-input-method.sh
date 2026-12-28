# DESCRIPTION: 开源中文输入法（默认 Fcitx5 + Rime 朙月拼音；可切换 Fcitx5 拼音 / IBus Rime / IBus 拼音 / 关闭）
# 模块：20-input-method.sh —— 全部为开源输入法，用户可随时更换
set -u

show_status() {
  local cur="未知"
  if [ -f "$HOME/.config/fcitx5/profile" ] && grep -q 'DefaultIM=rime' "$HOME/.config/fcitx5/profile" 2>/dev/null; then cur="Fcitx5 + Rime（朙月拼音·简体）"
  elif [ -f "$HOME/.config/fcitx5/profile" ] && grep -q 'DefaultIM=pinyin' "$HOME/.config/fcitx5/profile" 2>/dev/null; then cur="Fcitx5 中文拼音"
  elif [ -f /etc/default/im-config ] && grep -q 'IM_CONFIG_DEFAULT_MODE=ibus' /etc/default/im-config 2>/dev/null; then cur="IBus"
  elif [ -f "$HOME/.config/fcitx5/profile" ]; then cur="Fcitx5"
  fi
  echo "当前输入法：$cur"
  echo "已安装：$(dpkg-query -W -f='${Package} ${Version}\n' fcitx5 fcitx5-rime fcitx5-chinese-addons fcitx5-config-qt 2>/dev/null | tr '\n' ';' )"
  echo "切换方式：qianyu im set rime | pinyin | ibus-rime | ibus-pinyin | none ；也可在 系统设置 -> 输入法 中更换。"
}

use_fcitx5() {
  local default_im="$1"   # rime | pinyin
  mkdir -p "$HOME/.config/fcitx5"
  cat > "$HOME/.config/fcitx5/profile" <<EOF
[Groups/0]
Name=默认
Default Layout=us
DefaultIM=$default_im

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=$default_im
Layout=

[GroupOrder]
0=默认
EOF
  if [ "$default_im" = "rime" ]; then
    mkdir -p "$HOME/.config/fcitx5/rime"
    cat > "$HOME/.config/fcitx5/rime/default.custom.yaml" <<'EOF'
patch:
  schema_list:
    - schema: luna_pinyin_simp
    - schema: luna_pinyin
  menu/page_size: 8
EOF
  fi
  mkdir -p "$HOME/.config/environment.d"
  cat > "$HOME/.config/environment.d/im.conf" <<'EOF'
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
SDL_IM_MODULE=fcitx
EOF
  [ -w /etc/default ] 2>/dev/null && sed -i 's/^IM_CONFIG_DEFAULT_MODE=.*/IM_CONFIG_DEFAULT_MODE=fcitx5/' /etc/default/im-config 2>/dev/null || true
  pkill -f 'fcitx5' 2>/dev/null || true
  (nohup fcitx5 -d >/dev/null 2>&1 &) || true
  echo "已切换为 Fcitx5（默认方案：$default_im）。新登录的桌面与终端生效，Ctrl+空格 切换中英文。"
}

use_ibus() {
  local pkg="$1"   # ibus-rime | ibus-pinyin
  if [ "$(id -u)" -ne 0 ]; then
    echo "切换到 IBus 需要安装软件包，请执行：sudo qianyu im set $pkg" >&2; return 1
  fi
  apt-get update -qq && apt-get install -y -qq ibus ibus-rime ibus-pinyin ibus-gtk3 ibus-gtk4 2>&1 | tail -2
  sed -i 's/^IM_CONFIG_DEFAULT_MODE=.*/IM_CONFIG_DEFAULT_MODE=ibus/' /etc/default/im-config
  mkdir -p "$HOME/.config/environment.d"
  cat > "$HOME/.config/environment.d/im.conf" <<'EOF'
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
EOF
  pkill -f fcitx5 2>/dev/null || true
  (ibus-daemon -drx >/dev/null 2>&1 &) || true
  echo "已切换为 IBus（$pkg）。重新登录后生效。"
}

case "${1:-get}" in
  get|status) show_status ;;
  set)
    pkg="${2:-rime}"
    case "$pkg" in
      rime) use_fcitx5 rime ;;
      pinyin) use_fcitx5 pinyin ;;
      ibus-rime|ibus-pinyin) use_ibus "$pkg" ;;
      none) pkill -f fcitx5 2>/dev/null; pkill -f ibus-daemon 2>/dev/null; echo "已关闭输入法进程（下次登录仍会按系统默认启动，可修改 /etc/default/im-config）" ;;
      *) echo "用法: qianyu im set rime|pinyin|ibus-rime|ibus-pinyin|none" >&2; return 2 ;;
    esac ;;
  apply) echo "输入法模块已就绪（默认 Fcitx5 + Rime，可在 qianyu im 中自由切换）" ;;
  *) echo "用法: $0 get|set <方案>|apply" ;;
esac