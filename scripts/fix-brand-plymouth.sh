#!/bin/bash
# 启动画面去 Kubuntu 化：
#  1) rootfs 中创建 qianyu-text  Plymouth 主题，替换 default.plymouth 备选项，写 plymouthd.conf，移除 kubuntu-logo/kubuntu-text 主题
#  2) Calamares UEFI 启动项 id 改为 qianyu
#  3) 在 chroot 内重新生成 initrd（包含新主题），并替换 live ISO 的 casper/initrd
set -x
R=/root/qianyu-build/rootfs
T=$R/usr/share/plymouth/themes/qianyu-text
mkdir -p "$T"
cat > "$T/qianyu-text.plymouth" <<'EOF'
[Plymouth Theme]
Name=qianyu 1.0 LTS
Description=qianyu 现代简约启动画面
ModuleName=text

[text]
title=qianyu 1.0 LTS
black=0xf7f9fc
white=0x0a6ce8
EOF
ln -sfn /usr/share/plymouth/themes/qianyu-text/qianyu-text.plymouth "$R/etc/alternatives/default.plymouth"
mkdir -p "$R/etc/plymouth"
cat > "$R/etc/plymouth/plymouthd.conf" <<'EOF'
[Daemon]
Theme=qianyu-text
ShowDelay=0
DeviceTimeout=8
EOF
rm -rf "$R/usr/share/plymouth/themes/kubuntu-logo" "$R/usr/share/plymouth/themes/kubuntu-text"
sed -i 's/^efiBootloaderId:.*/efiBootloaderId: "qianyu"/' "$R/etc/calamares/modules/bootloader.conf"
grep -n efiBootloaderId "$R/etc/calamares/modules/bootloader.conf"

for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null; done
chroot $R /usr/sbin/update-initramfs -c -k 7.0.0-31-generic 2>&1 | tail -5
ls -lh $R/boot/initrd.img-7.0.0-31-generic
# 校验新 initrd 中包含 qianyu 主题、不含 kubuntu-logo
lsinitramfs $R/boot/initrd.img-7.0.0-31-generic 2>/dev/null | grep -i 'plymouth/themes' | head -12
if [ -s $R/boot/initrd.img-7.0.0-31-generic ]; then
  cp -f $R/boot/initrd.img-7.0.0-31-generic /root/qianyu-build/iso_tree/casper/initrd
  rm -f $R/boot/initrd.img-7.0.0-31-generic $R/boot/initrd.img.old
  echo "casper initrd replaced"
fi
ls -lh /root/qianyu-build/iso_tree/casper/initrd