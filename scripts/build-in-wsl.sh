#!/bin/bash
# qianyu 1.1 LTS ISO 构建脚本 —— 在 WSL2 Debian 中以 root 执行
# 用法: bash build-in-wsl.sh <stage>
#   stage: extract | unsquash | chroot | overlay | repack | mkiso | all
# 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
set -euo pipefail

PROJ=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
B=/root/qianyu-build
ISO="$PROJ/build/iso/kubuntu-24.04.5-desktop-amd64.iso"
ISO_TREE="$B/iso_tree"
ROOTFS="$B/rootfs"
SQUASH_REL="casper/$(ls "$PROJ/build/iso" >/dev/null 2>&1; echo)"  # 运行时探测
mkdir -p "$B"

log() { echo "[$(date '+%H:%M:%S')] $*"; }

ensure_iso() {
  # 物化 ISO 到 WSL 本地磁盘（drvfs 读取较慢且 xorriso 需要随机读）
  if [ ! -f "$B/base.iso" ]; then
    log "copying ISO to WSL filesystem..."
    cp "$ISO" "$B/base.iso"
  fi
}

stage_extract() {
  ensure_iso
  rm -rf "$ISO_TREE"; mkdir -p "$ISO_TREE"
  log "extracting ISO tree..."
  xorriso -osirrox on -indev "$B/base.iso" -extract / "$ISO_TREE" >/dev/null 2>&1
  chmod -R u+w "$ISO_TREE"
  log "ISO tree ready: $(ls "$ISO_TREE")"
}

stage_unsquash() {
  local sq
  sq="$(ls "$ISO_TREE"/casper/*.squashfs | head -1)"
  log "squashfs: $sq"
  unsquashfs -s "$sq" > "$B/squashfs.info" || true
  rm -rf "$ROOTFS"
  log "unsquashing rootfs..."
  unsquashfs -d "$ROOTFS" "$sq" > "$B/unsquash.log" 2>&1
  log "rootfs ready: $(du -sh "$ROOTFS" | cut -f1)"
}

bind_mounts() {
  mkdir -p "$ROOTFS/dev" "$ROOTFS/proc" "$ROOTFS/sys" "$ROOTFS/run"
  mountpoint -q "$ROOTFS/dev"  || mount --bind /dev "$ROOTFS/dev"
  mountpoint -q "$ROOTFS/proc" || mount --bind /proc "$ROOTFS/proc"
  mountpoint -q "$ROOTFS/sys"  || mount --bind /sys "$ROOTFS/sys"
  mountpoint -q "$ROOTFS/run"  || mount --bind /run "$ROOTFS/run"
}

umount_all() {
  for d in run sys proc dev/pts dev; do
    mountpoint -q "$ROOTFS/$d" 2>/dev/null && umount "$ROOTFS/$d" || true
  done
}

stage_chroot() {
  bind_mounts
  rm -f "$ROOTFS/etc/resolv.conf"; cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"
  # 品牌素材先行注入（chroot 内配置 SDDM/Calamares 需要）
  mkdir -p "$ROOTFS/usr/share/wallpapers/qianyu/contents/images" "$ROOTFS/usr/share/icons/hicolor/scalable/apps"
  cp -f "$PROJ/overlay/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png" "$ROOTFS/usr/share/wallpapers/qianyu/contents/images/"
  cp -f "$PROJ/overlay/usr/share/icons/hicolor/scalable/apps/qianyu.svg" "$ROOTFS/usr/share/icons/hicolor/scalable/apps/"
  sed -i 's/\r$//' "$PROJ/scripts/chroot-setup.sh"
  cp "$PROJ/scripts/chroot-setup.sh" "$ROOTFS/tmp/chroot-setup.sh"
  chmod +x "$ROOTFS/tmp/chroot-setup.sh"
  log "running chroot-setup.sh ..."
  env -i HOME=/root TERM=xterm PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
      DEBIAN_FRONTEND=noninteractive chroot "$ROOTFS" /bin/bash /tmp/chroot-setup.sh 2>&1 | tee "$B/chroot-setup.log" | tail -40
  log "chroot setup finished"
}

stage_overlay() {
  log "copying overlay..."
  cp -a "$PROJ/overlay/." "$ROOTFS/"
  # 统一修正由 Windows 盘拷入的文件权限（drvfs 为 777）
  local dirs=(
    "$ROOTFS/etc/qianyu" "$ROOTFS/usr/share/qianyu" "$ROOTFS/etc/skel"
    "$ROOTFS/etc/environment.d" "$ROOTFS/etc/profile.d" "$ROOTFS/etc/firefox/policies"
    "$ROOTFS/etc/modules-load.d" "$ROOTFS/etc/modprobe.d" "$ROOTFS/usr/share/wallpapers/qianyu"
    "$ROOTFS/usr/share/applications" "$ROOTFS/etc/xdg/autostart"
  )
  for d in "${dirs[@]}"; do [ -d "$d" ] && find "$d" -type d -exec chmod 0755 {} + && find "$d" -type f -exec chmod 0644 {} +; done
  for f in "$ROOTFS/etc/environment" "$ROOTFS/etc/issue" "$ROOTFS/etc/issue.net" "$ROOTFS/etc/motd" "$ROOTFS/etc/lsb-release" \
           "$ROOTFS/usr/lib/os-release" "$ROOTFS/etc/default/locale" "$ROOTFS/etc/default/im-config" \
           "$ROOTFS/etc/xdg/mimeapps.list" "$ROOTFS/etc/systemd/system/qianyu-firstboot.service" \
           "$ROOTFS/etc/polkit-1/rules.d/49-qianyu-nopasswd.rules" \
           "$ROOTFS/usr/share/icons/hicolor/scalable/apps/qianyu.svg" \
           "$ROOTFS/usr/share/wallpapers/qianyu/metadata.desktop" "$ROOTFS/usr/share/wallpapers/qianyu/metadata.json"; do
    [ -f "$f" ] && chmod 0644 "$f"
  done
  # 去掉 Windows(CRLF) 行尾，避免脚本/desktop 解析失败
  ( grep -rlI $'\r' "$ROOTFS/etc/qianyu" "$ROOTFS/usr/bin/qianyu" "$ROOTFS/usr/bin/qianyu-waydroid-ui" "$ROOTFS/usr/lib/qianyu" \
      "$ROOTFS/usr/share/qianyu" "$ROOTFS/etc/skel" "$ROOTFS/etc/environment.d" \
      "$ROOTFS/etc/profile.d" "$ROOTFS/etc/firefox" "$ROOTFS/usr/share/applications/qianyu"* \
      "$ROOTFS/etc/sudoers.d" "$ROOTFS/etc/polkit-1" "$ROOTFS/etc/systemd/system/qianyu-firstboot.service" \
      "$ROOTFS/etc/modules-load.d" "$ROOTFS/etc/modprobe.d" "$ROOTFS/etc/xdg/mimeapps.list" "$ROOTFS/etc/xdg/autostart" \
      "$ROOTFS/etc/default/locale" "$ROOTFS/etc/default/im-config" "$ROOTFS/etc/issue" "$ROOTFS/etc/issue.net" \
      "$ROOTFS/etc/motd" "$ROOTFS/etc/lsb-release" "$ROOTFS/usr/lib/os-release" "$ROOTFS/etc/environment" 2>/dev/null \
      | xargs -r sed -i 's/\r$//' ) || true
  # 权限修正
  chmod 0755 "$ROOTFS/usr/bin/qianyu" "$ROOTFS/usr/bin/qianyu-waydroid-ui" "$ROOTFS/usr/lib/qianyu"/*.sh "$ROOTFS"/etc/qianyu/modules/*.sh
  chmod 0440 "$ROOTFS/etc/sudoers.d/90-qianyu-nopasswd"
  # 系统文档软链
  rm -rf "$ROOTFS/usr/share/doc/qianyu"; ln -s /usr/share/qianyu/docs "$ROOTFS/usr/share/doc/qianyu"
  # 启用首次启动服务
  mkdir -p "$ROOTFS/etc/systemd/system/multi-user.target.wants"
  ln -sf /etc/systemd/system/qianyu-firstboot.service "$ROOTFS/etc/systemd/system/multi-user.target.wants/qianyu-firstboot.service"
  # 主题外观默认值模板（主题包 org.qianyu.win11 已在 chroot 阶段创建）
  mkdir -p "$ROOTFS/etc/qianyu/templates"
  cat > "$ROOTFS/etc/qianyu/templates/kdeglobals.append" <<'EOF'

[KDE]
LookAndFeelPackage=org.qianyu.win11
SingleClick=false
widgetStyle=Breeze

[General]
ColorScheme=BreezeDark
BrowserApplication=firefox.desktop
TerminalApplication=konsole.desktop

[Icons]
Theme=breeze-dark

[WM]
activeBackground=#1b1f27
inactiveBackground=#15181e
activeBlend=#3aa0ff
inactiveBlend=#3aa0ff
EOF
  # 默认面板布局模板（若已提供）
  if [ -f "$PROJ/scripts/appletsrc.template" ]; then
    cp -f "$PROJ/scripts/appletsrc.template" "$ROOTFS/etc/qianyu/templates/plasma-org.kde.plasma.desktop-appletsrc"
    cp -f "$PROJ/scripts/appletsrc.template" "$ROOTFS/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc"
  fi
  # 用户级环境变量默认示例
  mkdir -p "$ROOTFS/etc/skel/.config/environment.d"
  printf 'QIANYU_HOME=/usr/share/qianyu\nQIANYU_WEBSITE=https://qy69.cn\n' > "$ROOTFS/etc/skel/.config/environment.d/qianyu.conf"
  chmod 0644 "$ROOTFS/etc/skel/.config/environment.d/qianyu.conf"
  log "overlay done"
  if [ -f "$PROJ/scripts/patch-boot.sh" ]; then
    sed -i 's/\r$//' "$PROJ/scripts/patch-boot.sh"
    bash "$PROJ/scripts/patch-boot.sh"
  fi
}

stage_repack() {
  umount_all
  local sq; sq="$(ls "$ISO_TREE"/casper/*.squashfs | head -1)"
  log "original squashfs info:"; cat "$B/squashfs.info" | head -12
  log "repacking squashfs (this may take several minutes)..."
  # 压缩参数与原镜像保持一致（原镜像为 gzip）
  local comp="gzip"
  grep -qi 'Compression zstd' "$B/squashfs.info" && comp="zstd"
  grep -qi 'Compression xz' "$B/squashfs.info" && comp="xz"
  mksquashfs "$ROOTFS" "$sq.new" -comp "$comp" -b 128K -noappend -quiet
  mv "$sq.new" "$sq"
  log "new squashfs: $(du -h "$sq" | cut -f1)"
  # 更新 .disk/info
  if [ -f "$ISO_TREE/.disk/info" ]; then
    echo "qianyu 1.1 LTS \"Noble Numbat\" - Release amd64 ($(date +%Y%m%d)) · 蒙阴乾羽网络科技有限公司 qy69.cn" > "$ISO_TREE/.disk/info"
  fi
  # 重建 md5sum.txt（跳过自身）
  ( cd "$ISO_TREE" && rm -f md5sum.txt && find . -type f ! -name md5sum.txt ! -path './casper/*.squashfs' -print0 | xargs -0 md5sum > md5sum.txt ) || true
}

stage_mkiso() {
  local bootargs="$B/mkisofs.args"
  if [ ! -f "$bootargs" ]; then
    xorriso -indev "$B/base.iso" -report_el_torito as_mkisofs > "$bootargs" 2>/dev/null || true
  fi
  log "mkisofs args:"; cat "$bootargs"
  local out="$PROJ/qianyu-1.1-amd64.iso"
  rm -f "$out"
  # 用 eval 还原参数中的引号（卷标含空格），并将卷标改为 QIANYU_1_1
  local argstr
  argstr=$(sed -e "s/-V '[^']*'/-V QIANYU_1_1/" -e "s/-V \"[^\"]*\"/-V QIANYU_1_1/" "$bootargs" | tr '\n' ' ')
  eval "set -- $argstr"
  set -- -iso-level 3 "$@"
  ( cd "$ISO_TREE" && xorriso -as mkisofs "$@" -o "$out" . ) > "$B/mkiso-xorriso.log" 2>&1
  local rc=$?
  tail -4 "$B/mkiso-xorriso.log"
  if [ $rc -ne 0 ]; then log "mkisofs failed rc=$rc"; return 1; fi
  log "ISO built: $(du -h "$out" | cut -f1) -> $out"
}

case "${1:-all}" in
  extract)  stage_extract ;;
  unsquash) stage_unsquash ;;
  chroot)   stage_chroot ;;
  overlay)  stage_overlay ;;
  repack)   stage_repack ;;
  mkiso)    stage_mkiso ;;
  all)      stage_extract; stage_unsquash; stage_chroot; stage_overlay; stage_repack; stage_mkiso ;;
  *) echo "unknown stage: $1"; exit 1 ;;
esac