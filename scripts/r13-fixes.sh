#!/bin/bash
# qianyu 1.1 第 12/13/14 轮修复：关于此系统、删除用户反馈、APK/EXE 双击安装与右键管理、界面清晰度
set -e
R=/root/qianyu-build/rootfs
O=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
log(){ echo "[$(date +%T)] $*"; }

log "== 1) 关于此系统 =="
mkdir -p "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui" "$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui"
cp -f "$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml" "$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
cp -f "$O/etc/xdg/kcm-about-distrorc" "$R/etc/xdg/kcm-about-distrorc"
cp -f "$O/etc/xdg/kcm-about-distrorc" "$R/usr/share/kubuntu-default-settings/kf5-settings/kcm-about-distrorc"
mkdir -p "$O/usr/share/icons/hicolor/256x256/apps"
if [ ! -f "$O/usr/share/icons/hicolor/256x256/apps/qianyu.png" ]; then
  chroot "$R" rsvg-convert -w 256 -h 256 /usr/share/icons/hicolor/scalable/apps/qianyu.svg -o /tmp/qianyu.png
  mv -f "$R/tmp/qianyu.png" "$O/usr/share/icons/hicolor/256x256/apps/qianyu.png"
fi
cp -f "$O/usr/share/icons/hicolor/256x256/apps/qianyu.png" "$R/usr/share/icons/hicolor/256x256/apps/qianyu.png"

log "== 2) 删除 KDE「用户反馈」模块 =="
rm -f "$R/usr/share/applications/kcm_feedback.desktop" \
      "$R/usr/lib/x86_64-linux-gnu/qt5/plugins/plasma/kcms/systemsettings/kcm_feedback.so"
rm -rf "$R/usr/share/kpackage/kcms/kcm_feedback" "$R/usr/share/KDE/UserFeedbackConsole"
mkdir -p "$R/usr/share/applications/kcm_feedback.desktop.hidden"
rmdir "$R/usr/share/applications/kcm_feedback.desktop.hidden" 2>/dev/null || true
grep -rl 'kcm_feedback' "$R/etc/skel" "$R/etc/xdg" 2>/dev/null | while read -r f; do sed -i 's/kcm_feedback/kcm_about-distro/g' "$f"; done || true

log "== 3) APK / EXE 安装与右键管理 =="
mkdir -p "$O/etc/qianyu/modules" "$O/usr/share/kservices5/ServiceMenus" "$O/usr/share/applications"
cat > "$O/etc/qianyu/modules/40-waydroid-apk.sh" <<'QEOF'
#!/bin/bash
# DESCRIPTION: 安卓 APK 运行环境（Waydroid 容器，系统已内置离线安卓镜像，首次开机自动初始化）
# 模块：40-waydroid-apk.sh —— 安装/启动/卸载/权限管理 APK 应用，并自动生成桌面快捷方式
# 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
set -u
WAYDROID_CFG=/var/lib/waydroid/waydroid.cfg
IMG_DIR=/usr/share/waydroid-extra/images

load_binder() {
  if ! lsmod 2>/dev/null | grep -q '^binder_linux'; then
    if [ "$(id -u)" -eq 0 ]; then
      modprobe binder_linux devices="binder,hwbinder,vndbinder" 2>/dev/null || modprobe binder_linux 2>/dev/null || true
    else
      sudo modprobe binder_linux devices="binder,hwbinder,vndbinder" 2>/dev/null || true
    fi
  fi
}

images_builtin() { [ -f "$IMG_DIR/system.img" ] && [ -f "$IMG_DIR/vendor.img" ]; }

desktop_dir() {
  local d=""
  command -v xdg-user-dir >/dev/null 2>&1 && d="$(xdg-user-dir DESKTOP 2>/dev/null)"
  if [ -z "$d" ] || [ "$d" = "$HOME" ]; then d="$HOME/桌面"; fi
  mkdir -p "$d"; printf '%s' "$d"
}

notify() { command -v notify-send >/dev/null 2>&1 && notify-send -a "qianyu" -i "${3:-phone}" -t 6000 "$1" "$2" >/dev/null 2>&1 || true; }
waydroid_running() { waydroid status 2>/dev/null | grep -qi 'RUNNING'; }

brief_status() {
  if ! command -v waydroid >/dev/null 2>&1; then echo "未安装"; return; fi
  if [ -f "$WAYDROID_CFG" ]; then
    if waydroid_running; then echo "运行中"; else echo "已初始化并就绪，未启动（运行 qianyu apk launch 或从菜单打开“Android 应用”）"; fi
  elif images_builtin; then echo "已内置离线安卓镜像，首次开机自动初始化（也可运行 qianyu apk init）"
  else echo "已安装，尚未初始化（运行 qianyu apk init）"; fi
}

do_init() {
  if [ "$(id -u)" -eq 0 ]; then
    timeout 180 waydroid init -s VANILLA
    systemctl enable --now waydroid-container 2>/dev/null || true
  else
    timeout 180 sudo waydroid init -s VANILLA
    sudo systemctl enable --now waydroid-container 2>/dev/null || true
  fi
}

ensure_session() {
  load_binder
  if [ ! -f "$WAYDROID_CFG" ] && images_builtin; then
    echo "首次使用：正在用内置安卓镜像完成初始化（离线，无需联网）..."
    do_init
  fi
  [ -f "$WAYDROID_CFG" ] || { echo "尚未初始化安卓环境，请先运行: qianyu apk init" >&2; return 1; }
  if ! waydroid_running; then
    echo "正在启动 Waydroid 安卓环境..."
    (nohup waydroid session start >/tmp/qianyu-waydroid-session.log 2>&1 &)
    for _ in $(seq 1 45); do waydroid_running && break; sleep 1; done
  fi
  waydroid_running || { echo "Waydroid 启动失败，请查看 /tmp/qianyu-waydroid-session.log" >&2; return 1; }
  for _ in $(seq 1 40); do
    [ "$(waydroid shell getprop sys.boot_completed 2>/dev/null | tr -d '\r\n ')" = "1" ] && break
    sleep 1
  done
  return 0
}

resolve_pkg() {
  local arg="${1:-}"
  if [ -f "$arg" ]; then sed -n 's/^X-Qianyu-Android-Package=//p' "$arg" | head -1
  else printf '%s' "$arg"; fi
}

app_label() {
  local pkg="$1" label=""
  label="$(waydroid app list 2>/dev/null | tr -d '\r' | awk -v p="$pkg" '
    /^Name: / { name=substr($0,7) }
    /^packageName: / { if (substr($0,14)==p) { print name; exit } }')"
  [ -n "$label" ] || label="$(basename "$pkg")"
  printf '%s' "$label"
}

write_shortcut() {
  local pkg="$1" label="$2" dd file
  dd="$(desktop_dir)"; label="${label//\//-}"; file="$dd/${label}.desktop"
  if [ -f "$file" ] && ! grep -q "^X-Qianyu-Android-Package=${pkg}$" "$file" 2>/dev/null; then
    file="$dd/${label} (${pkg##*.}).desktop"
  fi
  cat > "$file" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=${label}
Name[zh_CN]=${label}
Comment=Android 应用（Waydroid）· 右键可打开、卸载或管理权限
Exec=/usr/bin/qianyu shortcut open %k
Icon=phone
Terminal=false
Categories=Application;
StartupNotify=true
X-Qianyu-Type=apk
X-Qianyu-Android-Package=${pkg}
Actions=Open;Uninstall;Permissions;

[Desktop Action Open]
Name=打开应用
Exec=/usr/bin/qianyu shortcut open %k

[Desktop Action Uninstall]
Name=卸载应用
Exec=/usr/bin/qianyu shortcut uninstall %k

[Desktop Action Permissions]
Name=权限管理
Exec=/usr/bin/qianyu shortcut permissions %k
EOF
  chmod 755 "$file"
  command -v gio >/dev/null 2>&1 && gio set "$file" metadata::trusted true >/dev/null 2>&1 || true
  printf '%s' "$file"
}

do_install() {
  local apk="${1:-}" apk_abs before after pkg label file
  [ -n "$apk" ] || { echo "用法: qianyu apk install <应用.apk>" >&2; exit 2; }
  [ -f "$apk" ] || { echo "找不到 APK 文件: $apk" >&2; exit 1; }
  command -v waydroid >/dev/null 2>&1 || { echo "Waydroid 未安装" >&2; exit 1; }
  apk_abs="$(readlink -f "$apk")"
  ensure_session || exit 1
  before="$(waydroid shell pm list packages -3 2>/dev/null | sed 's/^package://' | tr -d '\r' | sort)"
  echo "正在安装 APK：$apk"
  if ! waydroid app install "$apk_abs"; then
    echo "APK 安装失败（应用可能不兼容或已损坏）" >&2
    notify "安装失败" "APK 安装失败：$(basename "$apk")" "dialog-error"
    exit 1
  fi
  sleep 2
  after="$(waydroid shell pm list packages -3 2>/dev/null | sed 's/^package://' | tr -d '\r' | sort)"
  pkg="$(comm -13 <(printf '%s\n' "$before") <(printf '%s\n' "$after") | head -1)"
  if [ -z "$pkg" ]; then
    echo "APK 已安装，但未能识别新安装的包名（可能该应用已存在）；请查看「Android 应用」列表。" >&2
    notify "安装完成" "APK 已安装：$(basename "$apk")"
    exit 0
  fi
  label="$(app_label "$pkg")"
  file="$(write_shortcut "$pkg" "$label")"
  echo "APK 安装完成：$label ($pkg)"
  echo "已创建桌面快捷方式：$file"
  notify "安装完成" "${label} 已安装，并在桌面创建了快捷方式"
}

do_uninstall() {
  local arg="${1:-}" pkg label dd f
  pkg="$(resolve_pkg "$arg")"
  [ -n "$pkg" ] || { echo "用法: qianyu apk uninstall <桌面快捷方式|包名>" >&2; exit 2; }
  label="$(app_label "$pkg")"
  if command -v kdialog >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    kdialog --title "卸载应用" --warningyesno "确定要卸载「${label}」吗？\n（包名：${pkg}）\n卸载后桌面快捷方式也会一并删除。" || exit 0
  fi
  ensure_session || exit 1
  if waydroid app remove "$pkg" >/dev/null 2>&1; then echo "已卸载：$label ($pkg)"
  else echo "卸载失败：$pkg" >&2; notify "卸载失败" "无法卸载 ${label}" "dialog-error"; exit 1; fi
  dd="$(desktop_dir)"
  while IFS= read -r -d '' f; do rm -f "$f"; done < <(grep -lZ "^X-Qianyu-Android-Package=${pkg}$" "$dd"/*.desktop "$HOME/.local/share/applications"/*.desktop 2>/dev/null)
  notify "已卸载" "${label} 已卸载"
}

do_permissions() {
  local arg="${1:-}" pkg label dump
  pkg="$(resolve_pkg "$arg")"
  [ -n "$pkg" ] || { echo "用法: qianyu apk permissions <桌面快捷方式|包名>" >&2; exit 2; }
  label="$(app_label "$pkg")"
  if ! command -v kdialog >/dev/null 2>&1 || [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    echo "权限管理需要在图形界面下运行（需要 kdialog）" >&2; exit 1
  fi
  ensure_session || exit 1
  dump="$(waydroid shell dumpsys package "$pkg" 2>/dev/null | tr -d '\r')"
  is_granted() { printf '%s\n' "$dump" | grep -q "$1: granted=true"; }
  local groups=(
    "存储（照片/文件）|android.permission.READ_EXTERNAL_STORAGE android.permission.WRITE_EXTERNAL_STORAGE"
    "相机|android.permission.CAMERA"
    "麦克风|android.permission.RECORD_AUDIO"
    "位置信息|android.permission.ACCESS_FINE_LOCATION android.permission.ACCESS_COARSE_LOCATION"
    "联系人|android.permission.READ_CONTACTS android.permission.WRITE_CONTACTS"
    "电话|android.permission.READ_PHONE_STATE android.permission.CALL_PHONE"
    "短信|android.permission.READ_SMS android.permission.SEND_SMS"
    "日历|android.permission.READ_CALENDAR android.permission.WRITE_CALENDAR"
    "通知|android.permission.POST_NOTIFICATIONS"
    "蓝牙/附近设备|android.permission.BLUETOOTH_CONNECT android.permission.BLUETOOTH_SCAN"
  )
  local args=() item name perms first state picked one report=""
  for item in "${groups[@]}"; do
    name="${item%%|*}"; perms="${item#*|}"; first="${perms%% *}"
    state="off"; is_granted "$first" && state="on"
    args+=("$name" "$perms" "$state")
  done
  picked="$(kdialog --title "权限管理 · ${label}" --checklist --separate-output \
    "勾选允许的权限（取消勾选即收回），点击确定后生效：" "权限" "Android 权限" 12 "${args[@]}" 2>/dev/null)" || exit 0
  for item in "${groups[@]}"; do
    name="${item%%|*}"; perms="${item#*|}"
    if printf '%s\n' "$picked" | grep -qxF "$name"; then
      for one in $perms; do waydroid shell pm grant "$pkg" "$one" >/dev/null 2>&1 || true; done
      report="${report}允许：${name}\n"
    else
      for one in $perms; do waydroid shell pm revoke "$pkg" "$one" >/dev/null 2>&1 || true; done
    fi
  done
  printf '%b' "已更新「${label}」的权限：\n${report:-未勾选任何权限，已全部收回\n}"
  notify "权限已更新" "${label} 的权限设置已保存"
}

case "${1:-status}" in
  brief) brief_status ;;
  status)
    echo "Waydroid 状态：$(brief_status)"
    if command -v waydroid >/dev/null 2>&1; then
      echo "版本：$(dpkg-query -W -f='${Version}' waydroid 2>/dev/null)"
      waydroid status 2>&1 | sed 's/^/  /' | head -12
    fi
    if images_builtin; then echo "内置镜像：$IMG_DIR/system.img ($(du -h "$IMG_DIR/system.img" 2>/dev/null | cut -f1)) + vendor.img ($(du -h "$IMG_DIR/vendor.img" 2>/dev/null | cut -f1))"; fi
    echo "binder 模块：$(lsmod 2>/dev/null | awk '$1 ~ /^binder/ {printf "%s ", $1}' || true)"
    echo "提示：双击 .apk 即可安装并生成桌面快捷方式；右键桌面快捷方式可打开/卸载/权限管理。" ;;
  init)
    load_binder
    command -v waydroid >/dev/null 2>&1 || { echo "Waydroid 未安装" >&2; exit 1; }
    if [ -f "$WAYDROID_CFG" ]; then echo "Waydroid 已初始化：$(brief_status)"; exit 0; fi
    if images_builtin; then echo "正在初始化 Waydroid 安卓环境（使用系统已内置的离线镜像，无需联网下载）..."
    else echo "正在初始化 Waydroid 安卓系统（缺少内置镜像，将尝试联网下载，请耐心等待）..."; fi
    do_init
    echo "初始化完成。启动安卓：qianyu apk launch；安装 APK：直接双击 .apk 文件" ;;
  install) do_install "${2:-}" ;;
  open|launch-app)
    pkg="$(resolve_pkg "${2:-}")"
    [ -n "$pkg" ] || { echo "用法: qianyu apk open <桌面快捷方式|包名>" >&2; exit 2; }
    exec /usr/bin/qianyu-waydroid-run "$pkg" ;;
  uninstall|remove) do_uninstall "${2:-}" ;;
  permissions|perms) do_permissions "${2:-}" ;;
  launch)
    [ "$(id -u)" -eq 0 ] && { echo "请以普通用户运行：qianyu apk launch" >&2; exit 1; }
    [ -f "$WAYDROID_CFG" ] || images_builtin && do_init
    [ -f "$WAYDROID_CFG" ] || { echo "尚未初始化安卓环境，请先运行: qianyu apk init" >&2; exit 1; }
    (nohup /usr/bin/qianyu-waydroid-ui >/dev/null 2>&1 &)
    echo "已启动 Waydroid 安卓界面（首次启动约需 10-30 秒，请稍候）" ;;
  apply)
    load_binder
    [ "$(id -u)" -eq 0 ] && command -v systemctl >/dev/null 2>&1 && systemctl enable waydroid-container 2>/dev/null || true
    echo "Waydroid APK 模块就绪：$(brief_status)" ;;
  *) echo "用法: $0 status|init|install <apk>|open <快捷方式|包名>|uninstall <快捷方式|包名>|permissions <快捷方式|包名>|launch|brief|apply" ;;
esac
QEOF
chmod 755 "$O/etc/qianyu/modules/40-waydroid-apk.sh" "$O/etc/qianyu/modules/30-wine-exe.sh" "$O/usr/bin/qianyu-waydroid-run"

cat > "$O/usr/share/applications/qianyu-apk-install.desktop" <<'QEOF'
[Desktop Entry]
Type=Application
Name=安装 APK 应用
Name[en]=Install APK
Comment=双击 .apk 文件即可安装安卓应用并自动创建桌面快捷方式
Exec=/usr/bin/qianyu apk install %f
Icon=phone
Terminal=true
Categories=System;Utility;
MimeType=application/vnd.android.package-archive;
QEOF
cat > "$O/usr/share/applications/qianyu-wine.desktop" <<'QEOF'
[Desktop Entry]
Type=Application
Name=安装 Windows 程序（exe）
Name[en]=Install Windows program (exe)
Comment=双击 .exe 快速安装（Wine 独立环境）并自动创建桌面快捷方式
Exec=/usr/bin/qianyu exe install %f
Icon=wine
Terminal=false
NoDisplay=true
Categories=Utility;
MimeType=application/x-ms-dos-executable;application/x-msdownload;application/x-msi;application/vnd.microsoft.portable-executable;
QEOF

cp -f "$O/etc/qianyu/modules/30-wine-exe.sh" "$R/etc/qianyu/modules/30-wine-exe.sh"
cp -f "$O/etc/qianyu/modules/40-waydroid-apk.sh" "$R/etc/qianyu/modules/40-waydroid-apk.sh"
cp -f "$O/usr/bin/qianyu-waydroid-run" "$R/usr/bin/qianyu-waydroid-run"
cp -f "$O/usr/share/applications/qianyu-apk-install.desktop" "$R/usr/share/applications/qianyu-apk-install.desktop"
cp -f "$O/usr/share/applications/qianyu-wine.desktop" "$R/usr/share/applications/qianyu-wine.desktop"
mkdir -p "$R/usr/share/kservices5/ServiceMenus"
cp -f "$O/usr/share/kservices5/ServiceMenus/qianyu-app-manager.desktop" "$R/usr/share/kservices5/ServiceMenus/qianyu-app-manager.desktop"
mkdir -p "$R/usr/share/kservices5"
chmod 755 "$R/etc/qianyu/modules/30-wine-exe.sh" "$R/etc/qianyu/modules/40-waydroid-apk.sh" "$R/usr/bin/qianyu-waydroid-run"
chmod 644 "$R/usr/share/kservices5/ServiceMenus/qianyu-app-manager.desktop" "$R/usr/share/applications/qianyu-apk-install.desktop" "$R/usr/share/applications/qianyu-wine.desktop"

log "== 4) 更新 qianyu 命令入口 =="
perl -0pi -e 's/cmd_exe\(\) \{\n  local mod="\$QIANYU_MODULE_DIR\/30-wine-exe\.sh"\n  bash "\$mod" run "\$@"\n\}/cmd_exe() {\n  local mod="\$QIANYU_MODULE_DIR\/30-wine-exe.sh"\n  case "\${1:-}" in\n    status|run|install|launch|open|uninstall|dir|apply) bash "\$mod" "\$@" ;;\n    *) bash "\$mod" run "\$@" ;;\n  esac\n}/' "$R/usr/bin/qianyu"
perl -0pi -e 's/cmd_apk\(\) \{\n  local mod="\$QIANYU_MODULE_DIR\/40-waydroid-apk\.sh"\n  bash "\$mod" "\$\{1:-status\}" "\$\{2:-\}"\n\}/cmd_apk() {\n  local mod="\$QIANYU_MODULE_DIR\/40-waydroid-apk.sh"\n  if [ \$# -eq 0 ]; then bash "\$mod" status; else bash "\$mod" "\$@"; fi\n}\n\ncmd_shortcut() {\n  local bin="\/usr\/lib\/qianyu\/bin\/qianyu-shortcut"\n  if [ -x "\$bin" ]; then exec "\$bin" "\$@"; fi\n  echo "快捷方式管理组件未安装：\$bin" >\&2; return 1\n}/' "$R/usr/bin/qianyu"
perl -0pi -e 's/  apk\) shift; cmd_apk "\$@" ;;/  apk) shift; cmd_apk "\$@" ;;\n  shortcut) shift; cmd_shortcut "\$@" ;;/' "$R/usr/bin/qianyu"
grep -q 'shortcut) shift' "$R/usr/bin/qianyu" || sed -i 's/^  doctor) cmd_doctor ;;/  shortcut) shift; cmd_shortcut "$@" ;;\n  doctor) cmd_doctor ;;/' "$R/usr/bin/qianyu"
perl -0pi -e 's/  exe <程序\.exe> \[参数\]    用 Wine 运行 Windows 轻量 exe 程序\n/  exe install <安装包.exe>  双击 exe 的快速安装（独立 Wine 环境并生成桌面快捷方式）\n  exe <程序.exe> [参数]    用 Wine 直接运行 Windows 轻量 exe 程序\n  exe uninstall <快捷方式>  卸载 exe 应用（同时移除 Wine 环境与桌面快捷方式）\n/' "$R/usr/bin/qianyu"
perl -0pi -e 's/  apk install <应用\.apk>   安装 APK 应用到 Waydroid\n/  apk install <应用.apk>   安装 APK 并自动创建桌面快捷方式（双击 .apk 等效）\n  apk open <快捷方式|包名>  打开安卓应用（桌面快捷方式双击等效）\n  apk uninstall <快捷方式|包名>  卸载安卓应用并移除桌面快捷方式\n  apk permissions <快捷方式|包名>  图形化权限管理（允许\/收回权限）\n/' "$R/usr/bin/qianyu"
chmod 755 "$R/usr/bin/qianyu"
bash -n "$R/usr/bin/qianyu" && bash -n "$R/etc/qianyu/modules/30-wine-exe.sh" && bash -n "$R/etc/qianyu/modules/40-waydroid-apk.sh" && bash -n "$R/usr/bin/qianyu-waydroid-run" && echo "bash syntax ok"

log "== 5) Rust 快速组件（若已安装 rustc） =="
BIN="$R/usr/lib/qianyu/bin"
mkdir -p "$BIN" "$O/usr/lib/qianyu/bin"
if command -v rustc >/dev/null 2>&1 && [ -f /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-rust.sh ]; then
  bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-rust.sh "$BIN" && cp -f "$BIN"/* "$O/usr/lib/qianyu/bin/" || echo "rust build skipped/failed"
else
  echo "rustc 不可用：跳过 Rust 组件编译（功能由 bash 组件兜底）"
fi
# 兜底：qianyu-shortcut 的 bash 实现（无 Rust 二进制时也能用）
cat > "$R/usr/lib/qianyu/qianyu-shortcut.sh" <<'QEOF'
#!/bin/bash
# qianyu 桌面应用快捷方式统一入口（兜底实现；若存在 Rust 版 /usr/lib/qianyu/bin/qianyu-shortcut 则由 Rust 版处理）
set -u
field_of() { sed -n "s/^$2=//p" "$1" | head -1; }
t="$(field_of "$2" X-Qianyu-Type)"
case "${1:-}" in
  open)
    case "$t" in
      apk) exec /usr/bin/qianyu-waydroid-run "$(field_of "$2" X-Qianyu-Android-Package)" ;;
      exe) exec bash /etc/qianyu/modules/30-wine-exe.sh launch "$2" ;;
      *) echo "不是 qianyu 应用快捷方式：$2" >&2; exit 1 ;;
    esac ;;
  uninstall)
    case "$t" in
      apk) exec bash /etc/qianyu/modules/40-waydroid-apk.sh uninstall "$2" ;;
      exe) exec bash /etc/qianyu/modules/30-wine-exe.sh uninstall "$2" ;;
      *) echo "不是 qianyu 应用快捷方式：$2" >&2; exit 1 ;;
    esac ;;
  permissions)
    if [ "$t" = "apk" ]; then exec bash /etc/qianyu/modules/40-waydroid-apk.sh permissions "$2"; fi
    kdialog --title "权限管理" --msgbox "「$(field_of "$2" Name)」是 Windows（Wine）程序，没有安卓权限设置。" 2>/dev/null || echo "Windows 程序没有安卓权限设置"; exit 0 ;;
  dir)
    if [ "$t" = "exe" ]; then exec bash /etc/qianyu/modules/30-wine-exe.sh dir "$2"; fi
    kdialog --title "安装位置" --msgbox "安卓应用安装在 Waydroid 安卓环境中，不直接暴露文件路径。" 2>/dev/null || echo "安卓应用安装在 Waydroid 安卓环境中"; exit 0 ;;
  type) echo "$t" ;;
  *) echo "用法: qianyu shortcut open|uninstall|permissions|dir|type <桌面快捷方式>" ;;
esac
QEOF
ln -sf /usr/lib/qianyu/qianyu-shortcut.sh "$R/usr/lib/qianyu/bin/qianyu-shortcut-fallback" 2>/dev/null || true
cp -f "$R/usr/lib/qianyu/qianyu-shortcut.sh" "$O/usr/lib/qianyu/qianyu-shortcut.sh" 2>/dev/null || true
chmod 755 "$R/usr/lib/qianyu/qianyu-shortcut.sh"
# 如果 Rust 二进制不存在，把 fallback 安装为 qianyu-shortcut；存在则保留 Rust 版
if [ ! -x "$R/usr/lib/qianyu/bin/qianyu-shortcut" ]; then
  cp -f "$R/usr/lib/qianyu/qianyu-shortcut.sh" "$R/usr/lib/qianyu/bin/qianyu-shortcut"
  chmod 755 "$R/usr/lib/qianyu/bin/qianyu-shortcut"
fi

log "== 6) 界面清晰度/现代感调优 =="
python3 - <<'PYEOF' 2>/dev/null || true
PYEOF
for k in "$R/etc/xdg/kdeglobals" "$R/etc/skel/.config/kdeglobals" "$R/etc/qianyu/templates/kdeglobals.append" "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" "$O/etc/xdg/kdeglobals" "$O/etc/qianyu/templates/kdeglobals.append" "$O/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults"; do
  [ -f "$k" ] || continue
  sed -i -e 's/Noto Sans CJK SC,10,/Noto Sans CJK SC,11,/g' -e 's/Noto Sans CJK SC,8,/Noto Sans CJK SC,9,/g' "$k"
  grep -q '^XftHintStyle=' "$k" || sed -i '/^ColorScheme=/a XftAntialias=true\nXftHintStyle=hintslight\nXftSubPixel=none' "$k"
done
if [ -f "$R/etc/skel/.config/gtk-3.0/settings.ini" ]; then
  sed -i -e 's/^gtk-font-name=.*/gtk-font-name=Noto Sans CJK SC 11/' -e 's/^gtk-xft-hinting=.*/gtk-xft-hinting=1/' -e 's/^gtk-xft-hintstyle=.*/gtk-xft-hintstyle=hintslight/' "$R/etc/skel/.config/gtk-3.0/settings.ini"
fi
# 任务栏/时钟字体调大一点更清晰
for p in "$R/etc/qianyu/templates/plasma-org.kde.plasma.desktop-appletsrc" "$R/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc"; do
  [ -f "$p" ] && sed -i -e 's/^font=.*/font=Noto Sans CJK SC,11,-1,5,50,0,0,0,0,0/' "$p" || true
done

log "== 7) 文档同步（关于此系统 / 双击安装 / 右键管理） =="
for d in "$R/usr/share/qianyu/docs/SYSTEM.md" "$O/usr/share/qianyu/docs/SYSTEM.md" "$R/usr/share/qianyu/docs/manual.html" "$O/usr/share/qianyu/docs/manual.html"; do
  [ -f "$d" ] || continue
  sed -i -e 's/关于本机/关于此系统/g' -e 's/桌面“关于本机”/「系统设置 → 关于此系统」/g' "$d"
done
for d in "$R/usr/share/qianyu/docs/TUTORIAL.md" "$O/usr/share/qianyu/docs/TUTORIAL.md"; do
  [ -f "$d" ] || continue
  sed -i -e 's/系统设置 → 关于本机/系统设置 → 关于此系统/g' "$d"
done

log "== 8) 更新桌面数据库 =="
chroot "$R" update-desktop-database -q /usr/share/applications 2>/dev/null || true
chroot "$R" kbuildsycoca5 --noincremental >/dev/null 2>&1 || true
log "r13 fixes done"