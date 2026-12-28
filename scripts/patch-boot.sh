#!/bin/bash
# 修改 ISO 启动菜单为中文 qianyu 品牌（由 build-in-wsl.sh overlay 阶段调用）
set -e
IT=/root/qianyu-build/iso_tree

cat > "$IT/boot/grub/grub.cfg" <<'EOF'
set timeout=6
set default=0

loadfont unicode

set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

menuentry "启动或安装 qianyu 1.0 LTS（默认）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  --- quiet splash locale=zh_CN
	initrd	/casper/initrd
}
menuentry "qianyu 安全显卡模式（黑屏/花屏时使用）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz nomodeset  --- quiet splash locale=zh_CN
	initrd	/casper/initrd
}
menuentry "OEM 安装（厂商预装模式）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  --- quiet splash oem-config/enable=true locale=zh_CN
	initrd	/casper/initrd
}
grub_platform
if [ "$grub_platform" = "efi" ]; then
menuentry '从下一个卷启动' {
	exit 1
}
menuentry 'UEFI 固件设置' {
	fwsetup
}
else
menuentry '内存检测 (memtest86+)' {
	linux16 /boot/memtest86+x64.bin
}
fi
EOF

cat > "$IT/boot/grub/loopback.cfg" <<'EOF'
menuentry "启动或安装 qianyu 1.0 LTS（默认）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  iso-scan/filename=${iso_path} --- quiet splash locale=zh_CN
	initrd	/casper/initrd
}
menuentry "qianyu 安全显卡模式（黑屏/花屏时使用）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz nomodeset  iso-scan/filename=${iso_path} --- quiet splash locale=zh_CN
	initrd	/casper/initrd
}
menuentry "OEM 安装（厂商预装模式）" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  iso-scan/filename=${iso_path} --- quiet splash oem-config/enable=true locale=zh_CN
	initrd	/casper/initrd
}
EOF

# 如果 EFI 分区镜像里有独立 grub.cfg，也同步一份（EFI/boot 为 FAT 镜像时通常没有）
[ -f "$IT/EFI/BOOT/grub.cfg" ] && cp -f "$IT/boot/grub/grub.cfg" "$IT/EFI/BOOT/grub.cfg" || true

echo "boot configs patched (zh_CN / qianyu branding)"