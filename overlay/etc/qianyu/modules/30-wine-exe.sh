# DESCRIPTION: Windows 轻量 exe 运行环境（Wine 预装；双击 exe 快速安装并生成桌面快捷方式，右键可打开/卸载）
# 模块：30-wine-exe.sh —— 基于 Wine，每个应用使用独立 WINEPREFIX，互不干扰
# 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
set -u
export WINEDEBUG="${WINEDEBUG:--all}"
ROOT_DIR="$HOME/.local/share/qianyu/wine"

desktop_dir() {
  local d=""
  command -v xdg-user-dir >/dev/null 2>&1 && d="$(xdg-user-dir DESKTOP 2>/dev/null)"
  if [ -z "$d" ] || [ "$d" = "$HOME" ]; then d="$HOME/桌面"; fi
  mkdir -p "$d"
  printf '%s' "$d"
}

notify() { command -v notify-send >/dev/null 2>&1 && notify-send -a "qianyu" -i "${3:-wine}" -t 6000 "$1" "$2" >/dev/null 2>&1 || true; }

slugify() { # 文件名 -> 安全目录名
  local s="$1"
  s="${s%.exe}"; s="${s%.EXE}"
  s="$(printf '%s' "$s" | tr -c 'A-Za-z0-9._-' '-' | sed -e 's/-\+/-/g' -e 's/^-//' -e 's/-$//')"
  [ -n "$s" ] || s="app"
  printf '%s' "$s" | cut -c1-48
}

# 从 .desktop 读取字段
field_of() { sed -n "s/^$2=//p" "$1" | head -1; }

# 扫描 WINEPREFIX 查找安装出来的程序入口
detect_target() { # $1=prefix  -> 输出 unix 路径（.lnk 优先，其次 exe）
  local prefix="$1" p t best=""
  for d in "$prefix/drive_c/users"/*/Desktop "$prefix/drive_c/users/Public/Desktop"; do
    [ -d "$d" ] || continue
    for p in "$d"/*.lnk "$d"/*.LNK; do
      [ -f "$p" ] || continue
      case "$(basename "$p" | tr 'A-Z' 'a-z')" in
        *unins*|*uninst*|*readme*|*help*|*manual*) continue ;;
      esac
      printf '%s' "$p"; return 0
    done
  done
  for d in "$prefix/drive_c/users"/*/"Start Menu"/Programs "$prefix/drive_c/ProgramData/Microsoft/Windows/Start Menu/Programs"; do
    [ -d "$d" ] || continue
    p="$(find "$d" -maxdepth 4 -type f \( -iname '*.lnk' \) 2>/dev/null | grep -v -i -E 'unins|uninst|readme|help|manual|website|官网' | head -1)"
    if [ -n "$p" ]; then printf '%s' "$p"; return 0; fi
  done
  # 没有快捷方式：找 Program Files 下最可能的主程序（排除卸载程序）
  best="$(find "$prefix/drive_c/Program Files" "$prefix/drive_c/Program Files (x86)" -maxdepth 4 -type f -iname '*.exe' 2>/dev/null \
      | grep -v -i -E 'unins|uninst|setup|install|update|crash|report' | head -1)"
  [ -n "$best" ] && printf '%s' "$best"
  return 0
}

write_shortcut() { # $1=显示名 $2=prefix $3=target(unix 路径)
  local name="$1" prefix="$2" target="$3" dd file
  dd="$(desktop_dir)"
  name="${name//\//-}"; name="${name%.lnk}"; name="${name%.LNK}"
  file="$dd/${name}.desktop"
  if [ -f "$file" ] && ! grep -q "^X-Qianyu-WinePrefix=${prefix}$" "$file" 2>/dev/null; then
    file="$dd/${name} (Wine).desktop"
  fi
  cat > "$file" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=${name}
Name[zh_CN]=${name}
Comment=Windows 应用（Wine）· 右键可打开、卸载或打开安装目录
Exec=qianyu shortcut open %k
Icon=wine
Terminal=false
Categories=Application;Wine;
StartupNotify=true
X-Qianyu-Type=exe
X-Qianyu-WinePrefix=${prefix}
X-Qianyu-WineTarget=${target}
Actions=Open;Uninstall;Dir;

[Desktop Action Open]
Name=打开应用
Exec=qianyu shortcut open %k

[Desktop Action Uninstall]
Name=卸载应用
Exec=qianyu shortcut uninstall %k

[Desktop Action Dir]
Name=打开安装目录
Exec=qianyu shortcut dir %k
EOF
  chmod 755 "$file"
  command -v gio >/dev/null 2>&1 && gio set "$file" metadata::trusted true >/dev/null 2>&1 || true
  printf '%s' "$file"
}

do_install() {
  local exe="${1:-}" abs name slug prefix target file
  [ -n "$exe" ] || { echo "用法: qianyu exe install <安装包.exe>" >&2; exit 2; }
  [ -f "$exe" ] || { echo "找不到文件: $exe" >&2; exit 1; }
  command -v wine >/dev/null 2>&1 || { echo "Wine 未安装" >&2; exit 1; }
  abs="$(readlink -f "$exe")"
  name="$(basename "$exe")"
  slug="$(slugify "$name")"
  prefix="$ROOT_DIR/$slug"

  # 如果已经安装过：直接打开已有快捷方式（避免重复安装）
  local existing dd
  dd="$(desktop_dir)"
  existing="$(grep -l "^X-Qianyu-WinePrefix=${prefix}$" "$dd"/*.desktop 2>/dev/null | head -1)"
  if [ -n "$existing" ] && [ -n "$(field_of "$existing" X-Qianyu-WineTarget)" ]; then
    exec /usr/lib/qianyu/bin/qianyu-shortcut open "$existing"
  fi

  mkdir -p "$prefix"
  notify "正在安装" "正在准备安装 ${name}（首次会自动初始化 Wine 环境，请稍候）"
  echo "正在初始化 Wine 环境：$prefix"
  WINEPREFIX="$prefix" WINEDLLOVERRIDES="mscoree,mshtml=" wineboot -u >/dev/null 2>&1 || true
  # 等待 wineserver 完成初始化
  WINEPREFIX="$prefix" wineserver -w >/dev/null 2>&1 || true

  echo "正在运行安装程序：$name"
  WINEPREFIX="$prefix" WINEDLLOVERRIDES="mscoree,mshtml=" wine "$abs"
  rc=$?
  # 等待安装程序写入的所有 wineserver 进程退出
  WINEPREFIX="$prefix" wineserver -w >/dev/null 2>&1 || true
  if [ $rc -ne 0 ]; then
    echo "安装程序退出码：$rc（若已安装完成可忽略）" >&2
  fi

  target="$(detect_target "$prefix")"
  if [ -z "$target" ]; then
    # 便携版/单文件程序：直接以原 exe 作为启动目标（保留独立前缀）
    target="$abs"
  fi
  file="$(write_shortcut "$name" "$prefix" "$target")"
  echo "安装完成：$name"
  echo "已创建桌面快捷方式：$file"
  echo "提示：右键桌面快捷方式可「打开应用 / 卸载应用 / 打开安装目录」。"
  notify "安装完成" "${name} 已安装，并在桌面创建了快捷方式"
}

do_uninstall() {
  local arg="${1:-}" prefix target name dd uninst f
  [ -f "$arg" ] || { echo "用法: qianyu exe uninstall <桌面快捷方式>" >&2; exit 2; }
  prefix="$(field_of "$arg" X-Qianyu-WinePrefix)"
  name="$(field_of "$arg" Name)"
  [ -n "$prefix" ] && [ -d "$prefix" ] || { echo "找不到该应用的 Wine 安装目录：$prefix" >&2; exit 1; }
  if command -v kdialog >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    kdialog --title "卸载应用" --warningyesno "确定要卸载「${name}」吗？\n将删除该应用的 Wine 运行环境：\n${prefix}\n以及桌面快捷方式。" || exit 0
  fi
  # 优先运行程序自带的卸载程序
  uninst="$(find "$prefix/drive_c" -maxdepth 6 -type f \( -iname 'unins*.exe' -o -iname 'uninst*.exe' -o -iname 'uninstall*.exe' \) 2>/dev/null | head -1)"
  if [ -n "$uninst" ] && command -v wine >/dev/null 2>&1; then
    echo "找到程序自带卸载程序：$(basename "$uninst")，正在运行..."
    WINEPREFIX="$prefix" WINEDLLOVERRIDES="mscoree,mshtml=" wine "$uninst" || true
    WINEPREFIX="$prefix" wineserver -w >/dev/null 2>&1 || true
  fi
  WINEPREFIX="$prefix" wineserver -k >/dev/null 2>&1 || true
  rm -rf "$prefix"
  dd="$(desktop_dir)"
  while IFS= read -r -d '' f; do rm -f "$f"; done < <(grep -lZ "^X-Qianyu-WinePrefix=${prefix}$" "$dd"/*.desktop "$HOME/.local/share/applications"/*.desktop 2>/dev/null)
  echo "已卸载：$name"
  notify "已卸载" "${name} 已卸载"
}

do_launch() { # $1=prefix $2=target
  local prefix="$1" target="$2"
  [ -n "$prefix" ] && [ -d "$prefix" ] || { echo "Wine 前缀不存在：$prefix" >&2; exit 1; }
  [ -n "$target" ] || { echo "启动目标为空" >&2; exit 1; }
  if [ ! -f "$target" ]; then echo "找不到程序文件：$target" >&2; exit 1; fi
  case "${target,,}" in
    *.lnk) exec env WINEPREFIX="$prefix" WINEDLLOVERRIDES="mscoree,mshtml=" wine start /unix "$target" ;;
    *)     exec env WINEPREFIX="$prefix" WINEDLLOVERRIDES="mscoree,mshtml=" wine "$target" ;;
  esac
}

case "${1:-status}" in
  status)
    if command -v wine >/dev/null 2>&1; then
      echo "已启用：$(wine --version 2>/dev/null)  （每个应用使用独立 WINEPREFIX：$ROOT_DIR/<应用名>）"
      ls -1 "$ROOT_DIR" 2>/dev/null | sed 's/^/  已安装：/'
    else
      echo "未安装 Wine：sudo apt install wine"
    fi ;;
  run)
    shift
    [ $# -ge 1 ] || { echo "用法: qianyu exe run <程序.exe> [参数...]" >&2; exit 2; }
    exe="$1"
    [ -f "$exe" ] || { echo "找不到文件: $exe" >&2; exit 1; }
    command -v wine >/dev/null 2>&1 || { echo "Wine 未安装" >&2; exit 1; }
    shift
    exec env WINEPREFIX="${WINEPREFIX:-$HOME/.wine}" wine "$exe" "$@" ;;
  install) do_install "${2:-}" ;;
  launch|open)
    arg="${2:-}"
    [ -f "$arg" ] || { echo "用法: qianyu exe launch <桌面快捷方式>" >&2; exit 2; }
    do_launch "$(field_of "$arg" X-Qianyu-WinePrefix)" "$(field_of "$arg" X-Qianyu-WineTarget)" ;;
  uninstall|remove) do_uninstall "${2:-}" ;;
  dir)
    arg="${2:-}"
    prefix="$(field_of "$arg" X-Qianyu-WinePrefix)"
    [ -d "$prefix" ] || { echo "找不到安装目录：$prefix" >&2; exit 1; }
    exec dolphin "$prefix" ;;
  apply)
    echo "Wine exe 模块就绪：已注册 .exe 文件关联；双击 .exe 会快速安装并生成桌面快捷方式，右键快捷方式可打开/卸载。" ;;
  *) echo "用法: $0 status|run <exe>|install <安装包.exe>|launch <快捷方式>|uninstall <快捷方式>|dir <快捷方式>|apply" ;;
esac