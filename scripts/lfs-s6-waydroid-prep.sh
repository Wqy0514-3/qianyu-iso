#!/bin/bash
# 布置 Waydroid 离线镜像 + 启用 qianyu 安卓环境相关 systemd 服务（在 WSL Debian 上执行，操作 $LFS 文件树）
set -eu
LFS=/root/qianyu-lfs/lfs
IMG=/root/qianyu-lfs/sources/s6/waydroid/img/waydroid-image.pkg.tar.zst
DST=$LFS/usr/share/waydroid-extra/images
mkdir -p "$DST"
if [ ! -s "$DST/system.img" ] || [ ! -s "$DST/vendor.img" ]; then
  echo "解包安卓镜像到 $DST …"
  tar --zstd -xf "$IMG" -C "$LFS" --strip-components=4 usr/share/waydroid-extra/images/system.img usr/share/waydroid-extra/images/vendor.img
fi
ls -la "$DST"
file "$DST/system.img" "$DST/vendor.img" 2>/dev/null || true
# 二进制资产赋权
chmod 755 "$LFS/usr/bin/qianyu-android-init"
# systemd 启用（等价 systemctl enable）
mkdir -p "$LFS/etc/systemd/system/multi-user.target.wants"
ln -sf /usr/lib/systemd/system/waydroid-container.service "$LFS/etc/systemd/system/multi-user.target.wants/waydroid-container.service"
ln -sf /usr/lib/systemd/system/qianyu-waydroid-init.service "$LFS/etc/systemd/system/multi-user.target.wants/qianyu-waydroid-init.service"
ls -la "$LFS/etc/systemd/system/multi-user.target.wants/"
echo "== 运行时依赖自检 =="
for b in $LFS/usr/bin/waydroid $LFS/usr/bin/lxc-start $LFS/usr/bin/lxc-attach $LFS/usr/bin/lxc-info $LFS/usr/bin/lxc-stop $LFS/usr/sbin/dnsmasq $LFS/usr/sbin/iptables-legacy $LFS/usr/sbin/iptables; do
  [ -e "$b" ] && echo "OK $b" || echo "MISSING $b"
done
ls $LFS/usr/lib/waydroid/data/scripts/ $LFS/usr/lib/waydroid/tools/actions/ | head -20
ls $LFS/usr/lib/python3.12/site-packages | grep -iE 'gbinder|dbus|Cython'