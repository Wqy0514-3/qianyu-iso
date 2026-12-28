R=/root/qianyu-build/rootfs
echo "== resolv.conf =="; ls -la $R/etc/resolv.conf; cat $R/etc/resolv.conf
echo "== resolved unit =="; ls -la $R/etc/systemd/system/*.wants/systemd-resolved.service 2>/dev/null; ls -la $R/usr/lib/systemd/system/systemd-resolved.service 2>/dev/null; ls $R/etc/systemd/system/ 2>/dev/null | head -40
echo "== NetworkManager =="; chroot $R dpkg -l | grep -Ei 'network-manager|systemd-resolved|netplan|resolvconf|isc-dhcp|dhcpcd' | awk '{print $2,$3}'
echo "== netplan =="; ls -la $R/etc/netplan 2>/dev/null; for f in $R/etc/netplan/*; do echo "--$f"; cat "$f"; done 2>/dev/null
echo "== NM conf =="; ls $R/etc/NetworkManager/ $R/etc/NetworkManager/conf.d/ $R/etc/NetworkManager/system-connections/ 2>/dev/null; cat $R/etc/NetworkManager/NetworkManager.conf 2>/dev/null
echo "== resolved.conf =="; cat $R/etc/systemd/resolved.conf 2>/dev/null | grep -v '^#' | grep -v '^$'
echo "== /run/systemd/resolve =="; ls -la $R/run/systemd/resolve 2>/dev/null
echo "== non-chroot symlink target check =="; readlink $R/etc/resolv.conf
echo "== NM enabled? =="; ls -la $R/etc/systemd/system/multi-user.target.wants/ 2>/dev/null | head -30
echo "== dnsmasq/dhcp client scripts =="; ls $R/etc/dhcp/ 2>/dev/null