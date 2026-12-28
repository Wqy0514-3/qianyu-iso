#!/bin/bash
R=/root/qianyu-build/rootfs
PKGS="linux-firmware firmware-sof-signed intel-microcode amd64-microcode bluez bluedevil network-manager wpasupplicant wireless-regdb iw rfkill modemmanager usb-modeswitch libinput-tools xserver-xorg-input-libinput xserver-xorg-input-all xserver-xorg-input-wacom iio-sensor-proxy power-profiles-daemon exfatprogs ntfs-3g udisks2 usbutils pciutils dkms linux-headers-generic lm-sensors fprintd libpam-fprintd cups cups-filters cups-pk-helper printer-driver-all printer-driver-gutenprint printer-driver-postscript-hp hplip print-manager system-config-printer sane-utils sane-airscan avahi-daemon"
miss=0
for p in $PKGS; do
  s="$(dpkg-query --admindir="$R/var/lib/dpkg" -W -f='${Status}' "$p" 2>/dev/null)"
  case "$s" in
    *"install ok installed"*) echo "OK   $p" ;;
    *) echo "MISS $p [$s]"; miss=$((miss+1)) ;;
  esac
done
echo "MISSING_COUNT=$miss"
ls "$R/lib/firmware" | wc -l
du -sh "$R/lib/firmware" 2>/dev/null