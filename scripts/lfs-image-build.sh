#!/bin/bash
# qianyu LFS：把 $LFS 打包为可启动磁盘镜像（MBR + ext4 单分区 + GRUB BIOS）
# 仅在 WSL 宿主以 root 运行；只操作 /root/qianyu-lfs/images/ 下新建的镜像文件
set -euo pipefail
LFS=/root/qianyu-lfs/lfs
IMG=/root/qianyu-lfs/images/qianyu-1.0.0.raw
MNT=/mnt/qyroot
mkdir -p /root/qianyu-lfs/images "$MNT"

echo "[1/8] 写入 /etc/fstab"
cat > "$LFS/etc/fstab" << "EOF"
# qianyu OS 1.0.0 根文件系统
/dev/sda1  /  ext4  defaults,noatime,errors=remount-ro  1  1
EOF
: > "$LFS/etc/mtab"

echo "[2/8] 创建镜像文件并分区"
rm -f "$IMG"
truncate -s 16G "$IMG"
printf 'label: dos\nstart=2048, type=83, bootable\n' | sfdisk -q "$IMG"
LOOP=$(losetup -f --show -P "$IMG")
echo "LOOP=$LOOP"
sleep 2
P1="${LOOP}p1"
[ -b "$P1" ] || { echo "no partition device $P1"; ls -l "$LOOP"*; exit 1; }

echo "[3/8] 创建 ext4 文件系统（镜像内新分区）"
/usr/sbin/mkfs.ext4 -q -F -L qianyu-root -m 1 "$P1"

echo "[4/8] 挂载并拷贝根文件系统"
mount "$P1" "$MNT"
cp -a "$LFS"/. "$MNT"/
# 清理构建期残留（/build 是编译中间产物，不进镜像；/sources 是 bind 挂载的源码）
rm -rf "$MNT/build" "$MNT/tmp"/* "$MNT/tmp"/.[!.]* "$MNT/sources"/* "$MNT/proc"/* "$MNT/sys"/* "$MNT/run"/* 2>/dev/null || true
rm -rf "$MNT/dev"/* 2>/dev/null || true
mkdir -p "$MNT"/{dev,proc,sys,run,tmp,boot,root,home,srv,opt,var/tmp,media,mnt}
chmod 1777 "$MNT/tmp" "$MNT/var/tmp"
chmod 700 "$MNT/root"
touch "$MNT/etc/mtab"
sync

echo "[5/8] chroot 安装 GRUB 到镜像 MBR"
mount --bind /dev "$MNT/dev"
mkdir -p "$MNT/dev/pts" "$MNT/dev/shm"
mount -t devpts devpts "$MNT/dev/pts" || true
mount -t proc proc "$MNT/proc"
mount -t sysfs sysfs "$MNT/sys"
mount -t tmpfs tmpfs "$MNT/run"
chroot "$MNT" /usr/bin/env -i HOME=/root PATH=/usr/bin:/usr/sbin /usr/sbin/grub-install --target=i386-pc --boot-directory=/boot "$LOOP"

echo "[6/8] 写入 grub.cfg（仅 qianyu 菜单项）"
mkdir -p "$MNT/boot/grub"
cat > "$MNT/boot/grub/grub.cfg" << "EOF"
set default=0
set timeout=2
insmod part_msdos
insmod ext2
insmod all_video
set color_normal=white/black
set color_highlight=black/light-gray

menuentry "qianyu OS 1.0.0" {
    linux /boot/vmlinuz-6.8.12-qianyu root=/dev/sda1 ro quiet loglevel=3
}
EOF
sync

echo "[7/8] 卸载并完成"
for m in "$MNT/run" "$MNT/sys" "$MNT/proc" "$MNT/dev/pts" "$MNT/dev"; do mountpoint -q "$m" && umount "$m" || true; done
sync
umount "$MNT"
losetup -d "$LOOP"
ls -lh "$IMG"
du -h "$IMG"
echo "[8/8] 已生成 $IMG"