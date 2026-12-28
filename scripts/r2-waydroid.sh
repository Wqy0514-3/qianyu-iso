set -e
R=/root/qianyu-build/rootfs

cat > $R/etc/qianyu/modules/40-waydroid-apk.sh <<'EOF'
# DESCRIPTION: 安卓 APK 运行环境（Waydroid 容器，系统已内置离线安卓镜像，首次开机自动初始化）
# 模块：40-waydroid-apk.sh —— 安装/管理 APK 应用
set -u
WAYDROID_CFG=/var/lib/waydroid/waydroid.cfg
IMG_DIR=/usr/share/waydroid-extra/images

load_binder() {
  if ! lsmod 2>/dev/null | grep -q '^binder_linux'; then
    if [ "$(id -u)" -eq 0 ]; then
      modprobe binder_linux devices="binder,hwbinder,vndbinder" 2>/dev/null || \
        modprobe binder_linux 2>/dev/null || true
    else
      sudo modprobe binder_linux devices="binder,hwbinder,vndbinder" 2>/dev/null || true
    fi
  fi
}

images_builtin() {
  [ -f "$IMG_DIR/system.img" ] && [ -f "$IMG_DIR/vendor.img" ]
}

brief_status() {
  if ! command -v waydroid >/dev/null 2>&1; then echo "未安装"; return; fi
  if [ -f "$WAYDROID_CFG" ]; then
    if waydroid status 2>/dev/null | grep -qi 'RUNNING'; then echo "运行中"; else echo "已初始化并就绪，未启动（运行 qianyu apk launch 或从菜单打开“Android 应用”）"; fi
  elif images_builtin; then
    echo "已内置离线安卓镜像，首次开机自动初始化（也可运行 qianyu apk init 立即初始化，无需联网）"
  else
    echo "已安装，尚未初始化（运行 qianyu apk init）"
  fi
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

case "${1:-status}" in
  brief) brief_status ;;
  status)
    echo "Waydroid 状态：$(brief_status)"
    if command -v waydroid >/dev/null 2>&1; then
      echo "版本：$(dpkg-query -W -f='${Version}' waydroid 2>/dev/null)"
      waydroid status 2>&1 | sed 's/^/  /' | head -12
    fi
    if images_builtin; then
      echo "内置镜像：$IMG_DIR/system.img ($(du -h "$IMG_DIR/system.img" 2>/dev/null | cut -f1)) + vendor.img ($(du -h "$IMG_DIR/vendor.img" 2>/dev/null | cut -f1))"
    fi
    echo "binder 模块：$(lsmod 2>/dev/null | awk '$1 ~ /^binder/ {printf "%s ", $1}' || true)"
    echo "提示：Waydroid 需要 Wayland 桌面会话（qianyu 默认 X11 桌面已内置嵌套 Wayland 合成器 weston，运行 qianyu apk launch 即可）。" ;;
  init)
    load_binder
    if ! command -v waydroid >/dev/null 2>&1; then echo "Waydroid 未安装" >&2; exit 1; fi
    if [ -f "$WAYDROID_CFG" ]; then echo "Waydroid 已初始化：$(brief_status)"; exit 0; fi
    if images_builtin; then
      echo "正在初始化 Waydroid 安卓环境（使用系统已内置的离线镜像，无需联网下载）..."
    else
      echo "正在初始化 Waydroid 安卓系统（缺少内置镜像，将尝试联网下载，请耐心等待）..."
    fi
    do_init
    echo "初始化完成。启动安卓：qianyu apk launch（或开始菜单“Android 应用”）；安装 APK：qianyu apk install 应用.apk" ;;
  install)
    apk="${2:-}"
    [ -n "$apk" ] || { echo "用法: qianyu apk install <应用.apk>" >&2; exit 2; }
    [ -f "$apk" ] || { echo "找不到 APK 文件: $apk" >&2; exit 1; }
    load_binder
    if [ ! -f "$WAYDROID_CFG" ]; then
      if images_builtin; then
        echo "首次使用：正在用内置安卓镜像完成初始化（离线，无需联网）..."
        do_init
        [ -f "$WAYDROID_CFG" ] || { echo "安卓环境初始化失败，请查看: qianyu apk init" >&2; exit 1; }
      else
        echo "尚未初始化安卓环境，请先运行: qianyu apk init" >&2; exit 1
      fi
    fi
    waydroid status 2>/dev/null | grep -qi 'RUNNING' || { echo "正在启动 Waydroid 会话..."; (nohup waydroid session start >/dev/null 2>&1 &); sleep 6; }
    waydroid app install "$(readlink -f "$apk")" && echo "APK 安装完成：$apk" ;;
  launch)
    if [ "$(id -u)" -eq 0 ]; then echo "请以普通用户运行：qianyu apk launch" >&2; exit 1; fi
    if [ ! -f "$WAYDROID_CFG" ]; then
      images_builtin && do_init
    fi
    [ -f "$WAYDROID_CFG" ] || { echo "尚未初始化安卓环境，请先运行: qianyu apk init" >&2; exit 1; }
    (nohup /usr/bin/qianyu-waydroid-ui >/dev/null 2>&1 &)
    echo "已启动 Waydroid 安卓界面（首次启动约需 10-30 秒，请稍候）" ;;
  apply)
    load_binder
    if [ "$(id -u)" -eq 0 ] && command -v systemctl >/dev/null 2>&1; then systemctl enable waydroid-container 2>/dev/null || true; fi
    echo "Waydroid APK 模块就绪：$(brief_status)" ;;
  *) echo "用法: $0 status|init|install <apk>|launch|brief|apply" ;;
esac
EOF
chmod 0755 $R/etc/qianyu/modules/40-waydroid-apk.sh

# ---- firstboot：首次开机自动用内置镜像离线初始化安卓环境 ----
cat > $R/tmp/qa_firstboot.py <<'PYEOF'
import pathlib
p = pathlib.Path('/usr/lib/qianyu/qianyu-firstboot.sh')
t = p.read_text(encoding='utf-8')
anchor = "# 2) 定位主用户（uid 1000）"
block = '''# 1.5) Waydroid 安卓环境：用系统已内置的离线镜像自动初始化（无需联网）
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

'''
if '1.5) Waydroid' not in t:
    t = t.replace(anchor, block + anchor, 1)
p.write_text(t, encoding='utf-8')
print('FIRSTBOOT_PATCHED')
PYEOF
chroot $R python3 /tmp/qa_firstboot.py

# ---- 70-docs.sh 状态文案补充 manual.html ----
sed -i 's#echo "系统文档已就位：$DOCS/SYSTEM.md（系统介绍）、TUTORIAL.md（使用教程）、MODULES.md（模块说明）、AGENT-GUIDE.md（Agent 读取指南）"#echo "系统文档已就位：$DOCS/SYSTEM.md（系统介绍）、TUTORIAL.md（使用教程）、MODULES.md（模块说明）、AGENT-GUIDE.md（Agent 指南）、manual.html（中文图文手册）"#' $R/etc/qianyu/modules/70-docs.sh

# ---- 检查 ----
bash -n $R/etc/qianyu/modules/40-waydroid-apk.sh && echo SYNTAX_40_OK
bash -n $R/usr/lib/qianyu/qianyu-firstboot.sh && echo SYNTAX_FB_OK
grep -n "Waydroid" $R/usr/lib/qianyu/qianyu-firstboot.sh | head -5
echo WAYDROID_STEP_OK