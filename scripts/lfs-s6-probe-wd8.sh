#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "=== net tools in LFS ==="
for t in iptables iptables-legacy iptables-nft ip6tables nft ip ifconfig dnsmasq brctl sysctl modprobe losetup mount.binder; do
  p=$(ls $L/usr/sbin/$t $L/usr/bin/$t $L/sbin/$t 2>/dev/null | head -1); echo "$t: ${p:-NO}"
done
echo "=== waydroid-net.sh ==="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/1.6.3/data/scripts/waydroid-net.sh" | sed -n '1,140p'
echo "=== systemd unit ==="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/1.6.3/systemd/waydroid-container.service"
echo "=== postinst ==="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/1.6.3/debian/waydroid.postinst"