#!/bin/bash
# qianyu OS 1.0.0 最终 ISO 构建脚本（在 WSL Debian 主机上运行）
# 产物：/root/qianyu-lfs/iso/qianyu-1.0.0-amd64.iso
# 结构：BIOS + UEFI 混合启动 GRUB（中文菜单） + 只读 SquashFS 根 + 自建 busybox initramfs（overlay 可写）
#       + 硬盘安装器 qianyu-install + 预置 64 MiB FAT32 ESP（含 UEFI BOOTX64.EFI）
# 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
set -euo pipefail

ROOT=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
L=/root/qianyu-lfs/lfs
W=/root/qianyu-lfs/iso
TREE="$W/tree"
INITRD="$W/initrd"
KVER=6.8.12-qianyu
OUT="$W/qianyu-1.0.0-amd64.iso"
VOLID=QIANYU_1_0

export PATH=/usr/sbin:/usr/bin:/sbin:/bin

echo "== [1/9] 同步仓库文档与组件到 LFS =="
bash "$ROOT/scripts/lfs-sync-systemfiles.sh"

# 准备实时安装器依赖的 grub 字体与版本标记
mkdir -p "$L/boot/grub/fonts"
cp -f /usr/share/grub/unicode.pf2 "$L/boot/grub/fonts/unicode.pf2"
printf 'qianyu OS 1.0.0\n' > "$L/etc/qianyu-version"
rm -rf "$W/tree" "$W/initrd" "$W/initrd.img" "$W/esp.img" "$W/bootx64.efi"
mkdir -p "$W" "$TREE/boot/grub/fonts" "$TREE/qianyu"

echo "== [2/9] 压缩根文件系统为 SquashFS（zstd，约 2–5 分钟） =="
rm -f "$TREE/qianyu/rootfs.squashfs"
if [ "${SKIP_SQUASH:-0}" = "1" ] && [ -f "/root/qianyu-lfs/iso/rootfs.cached.squashfs" ]; then
    cp -f "/root/qianyu-lfs/iso/rootfs.cached.squashfs" "$TREE/qianyu/rootfs.squashfs"
else
# 内核 CONFIG_SQUASHFS_ZLIB=y（未启用 zstd），因此使用 gzip 压缩
mksquashfs "$L" "$TREE/qianyu/rootfs.squashfs" \
    -noappend -comp gzip -b 256K -no-progress \
    -e build sources proc sys run tmp dev root/.cache root/.bash_history var/cache var/tmp var/log/qianyu/session.log \
    >/root/qianyu-lfs/iso/mksquashfs.log 2>&1
cp -f "$TREE/qianyu/rootfs.squashfs" "/root/qianyu-lfs/iso/rootfs.cached.squashfs"
fi
ls -lh "$TREE/qianyu/rootfs.squashfs"

echo "== [3/9] 复制内核 / GRUB 字体 / 生成 Live GRUB 菜单 =="
cp -f "$L/boot/vmlinuz-$KVER" "$TREE/boot/vmlinuz-$KVER"
cp -f /usr/share/grub/unicode.pf2 "$TREE/boot/grub/fonts/unicode.pf2"
cat > "$TREE/boot/grub/grub.cfg" <<'EOF'
set default=0
set timeout=10
insmod all_video
insmod gfxterm
insmod part_gpt
insmod part_msdos
insmod ext2
insmod iso9660
insmod fat
loadfont unicode
terminal_output gfxterm
set gfxmode=1024x768,800x600,auto
set color_normal=white/black
set color_highlight=black/light-gray
set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

menuentry "启动 qianyu OS 1.0.0（推荐，AMD/Intel/NVIDIA 开源显卡驱动）" {
    linux /boot/vmlinuz-6.8.12-qianyu quiet loglevel=3
    initrd /boot/initrd.img-6.8.12-qianyu
}
menuentry "启动 qianyu OS 1.0.0（安全模式 fallback：nomodeset）" {
    linux /boot/vmlinuz-6.8.12-qianyu loglevel=3 nomodeset
    initrd /boot/initrd.img-6.8.12-qianyu
}
menuentry "安装 qianyu OS 1.0.0 到硬盘（推荐，自动打开安装器）" {
    linux /boot/vmlinuz-6.8.12-qianyu quiet loglevel=3 qianyu.install=1
    initrd /boot/initrd.img-6.8.12-qianyu
}
menuentry "安装 qianyu OS 1.0.0 到硬盘（安全模式 fallback：nomodeset）" {
    linux /boot/vmlinuz-6.8.12-qianyu loglevel=3 nomodeset qianyu.install=1
    initrd /boot/initrd.img-6.8.12-qianyu
}
menuentry "重启电脑" {
    reboot
}
menuentry "关闭电脑" {
    halt
}
EOF

echo "== [4/9] 生成 busybox initramfs =="
mkdir -p "$INITRD/bin" "$INITRD/sbin" "$INITRD/dev" "$INITRD/proc" "$INITRD/sys" \
         "$INITRD/run" "$INITRD/cdrom" "$INITRD/lower" "$INITRD/newroot" "$INITRD/tmp" \
         "$INITRD/lib" "$INITRD/lib64" "$INITRD/usr/bin" "$INITRD/usr/sbin"
install -m 755 /usr/bin/busybox "$INITRD/bin/busybox"
for a in sh mount umount losetup mkdir mknod sleep cat echo ls test grep dmesg switch_root poweroff reboot printf tail head; do
    ln -sf /bin/busybox "$INITRD/bin/$a"
done
# 复制 busybox 依赖的动态库
ldd /usr/bin/busybox | awk '{for(i=1;i<=NF;i++) if ($i ~ /^\//) print $i}' | while read -r lib; do
    [ -f "$lib" ] || continue
    mkdir -p "$INITRD$(dirname "$lib")"
    cp -nL "$lib" "$INITRD$lib"
done
# 加入 exFAT 模块：Ventoy 启动盘上的 ISO 存放在 exFAT 数据分区，Live 启动失败时需要从该分区回退查找 ISO
mkdir -p "$INITRD/lib/modules"
if [ -f "$L/lib/modules/$KVER/kernel/fs/exfat/exfat.ko" ]; then
    cp -fL "$L/lib/modules/$KVER/kernel/fs/exfat/exfat.ko" "$INITRD/lib/modules/exfat.ko"
fi
install -m 755 "$ROOT/scripts/lfs-live-init" "$INITRD/init"
(cd "$INITRD" && find . -print0 | cpio --null -o --format=newc 2>/dev/null | gzip -9 > "$W/initrd.img")
cp -f "$W/initrd.img" "$TREE/boot/initrd.img-$KVER"
ls -lh "$TREE/boot/initrd.img-$KVER"

echo "== [5/9] 生成 UEFI 独立启动文件 BOOTX64.EFI =="
cat > "$W/efi-embedded.cfg" <<'EOF'
search --no-floppy --file --set=root /boot/vmlinuz-6.8.12-qianyu
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
EOF
grub-mkstandalone --format=x86_64-efi --output="$W/bootx64.efi" \
    --modules="part_gpt part_msdos ext2 fat iso9660 search search_fs_file configfile normal linux boot echo test true all_video gfxterm font efi_gop efi_uga loopback" \
    "boot/grub/grub.cfg=$W/efi-embedded.cfg" \
    "boot/grub/fonts/unicode.pf2=/usr/share/grub/unicode.pf2"
ls -lh "$W/bootx64.efi"
file "$W/bootx64.efi"

echo "== [6/9] 制作 64 MiB FAT32 ESP 镜像（供安装器写入硬盘 UEFI 分区） =="
MKFAT=$(command -v mkfs.fat || command -v mkfs.vfat)
dd if=/dev/zero of="$W/esp.img" bs=1M count=64 status=none
"$MKFAT" -F 32 -n QIANYU_ESP "$W/esp.img" >/dev/null
mmd -i "$W/esp.img" ::/EFI ::/EFI/BOOT
mcopy -i "$W/esp.img" "$W/bootx64.efi" ::/EFI/BOOT/BOOTX64.EFI
cp -f "$W/esp.img" "$TREE/qianyu/esp.img"
# 校验 ESP 内容
mdir -i "$W/esp.img" ::/EFI/BOOT

echo "== [7/9] 写入发布信息到光盘 =="
cat > "$TREE/qianyu/RELEASE.txt" <<'EOF'
qianyu OS 1.0.0（LFS 12.2 + systemd + Linux 6.8.12-qianyu）
蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
本光盘为试用体验 + 硬盘安装二合一镜像：
- 启动进入试用桌面后可体验完整系统，不修改硬盘
- 桌面“安装 qianyu”图标或启动菜单第二项可打开安装器，将系统安装到硬盘（支持 BIOS / UEFI）
- 系统内置 Firefox、Wine、Waydroid 安卓环境、fcitx5 中文输入法、全量硬件固件
EOF

echo "== [8/9] 生成 BIOS + UEFI 混合可启动 ISO =="
rm -f "$OUT"
grub-mkrescue -o "$OUT" \
    --product-name "qianyu OS 1.0.0" --product-version "1.0.0" \
    -V "$VOLID" "$TREE" >/root/qianyu-lfs/iso/grub-mkrescue.log 2>&1
ls -lh "$OUT"

echo "== [9/9] 校验 ISO =="
file "$OUT"
xorriso -indev "$OUT" -report_el_torito plain 2>&1 | grep -E "El Torito|Volume id|boot|platform" | head -20 || true
sha256sum "$OUT" | tee "$OUT.sha256"
echo "ISO 构建完成：$OUT"