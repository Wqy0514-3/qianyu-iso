#!/bin/bash
# 修复 telemetry-off.sh 误删的 sddm / xorg：在 rootfs chroot 中重装并恢复 display-manager
set -x
R=/root/qianyu-build/rootfs
mkdir -p $R/dev $R/proc $R/sys
mountpoint -q $R/dev || mount --bind /dev $R/dev
mountpoint -q $R/proc || mount --bind /proc $R/proc
mountpoint -q $R/sys || mount --bind /sys $R/sys
cp -L /etc/resolv.conf $R/etc/resolv.conf

chroot $R bash -c '
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq || exit 11
apt-get install -y --no-install-recommends sddm xorg xserver-xorg || exit 12
apt-get install -y --no-install-recommends xserver-xorg-input-all xserver-xorg-video-all 2>/dev/null
ln -sf /lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service
ls -la /etc/systemd/system/display-manager.service
ls /etc/systemd/system/multi-user.target.wants/ | grep -i sddm
dpkg -l sddm xorg xserver-xorg sddm-theme-breeze | tail -5
ls /usr/share/xsessions/
ls /usr/share/sddm/themes/
'

# 确保主用户桌面会话可用；确认等离子仍安装
chroot $R bash -c 'dpkg -l plasma-desktop plasma-workspace plasma-session | tail -4; which startplasma-wayland startplasma-x11 sddm'

# 记录修复后的关键包状态（供审计）
chroot $R bash -c 'dpkg -l sddm xorg xserver-xorg 2>/dev/null | grep ^ii' > /root/qianyu-build/sddm-restored.txt

for d in sys proc dev; do umount $R/$d 2>/dev/null; done
echo "FIX_SDDM_DONE=$?"