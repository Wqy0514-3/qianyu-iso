#!/bin/bash
# 在 rootfs chroot 中安装硬件驱动/固件 + 打印扫描驱动（离线打包进 ISO）
set -e
ROOTFS=/root/qianyu-build/rootfs
LOG=/root/qianyu-build/drivers-install.log
exec > >(tee "$LOG") 2>&1
echo "== install drivers $(date) =="

bind_mounts() {
  mountpoint -q "$ROOTFS/dev"  || mount --bind /dev "$ROOTFS/dev"
  mountpoint -q "$ROOTFS/proc" || mount --bind /proc "$ROOTFS/proc"
  mountpoint -q "$ROOTFS/sys"  || mount --bind /sys "$ROOTFS/sys"
  mountpoint -q "$ROOTFS/run"  || mount --bind /run "$ROOTFS/run"
}
umount_all() {
  for d in run sys proc dev; do
    mountpoint -q "$ROOTFS/$d" 2>/dev/null && umount "$ROOTFS/$d" || true
  done
}
trap umount_all EXIT
bind_mounts
cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf" 2>/dev/null || true

cat > "$ROOTFS/tmp/drivers-pkgs.sh" <<'EOS'
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
# ---- 驱动与固件 ----
PKGS="linux-firmware firmware-sof-signed intel-microcode amd64-microcode \
bluez bluedevil network-manager wpasupplicant wireless-regdb iw rfkill \
modemmanager usb-modeswitch usb-modeswitch-data libinput-tools \
xserver-xorg-input-libinput xserver-xorg-input-all xserver-xorg-input-wacom \
iio-sensor-proxy power-profiles-daemon exfatprogs ntfs-3g udisks2 \
usbutils pciutils dkms linux-headers-generic lm-sensors \
fprintd libpam-fprintd"
# ---- 打印与扫描 ----
PRINT="cups cups-filters cups-pk-helper printer-driver-all printer-driver-gutenprint \
printer-driver-postscript-hp hplip print-manager system-config-printer \
sane-utils sane-airscan avahi-daemon"
apt-get install -y --no-install-recommends $PKGS $PRINT
apt-get clean
rm -rf /var/lib/apt/lists/*
echo "DRIVERS_INSTALL_OK"
EOS
chmod +x "$ROOTFS/tmp/drivers-pkgs.sh"
chroot "$ROOTFS" /bin/bash /tmp/drivers-pkgs.sh
rm -f "$ROOTFS/tmp/drivers-pkgs.sh"
echo "== done $(date) =="