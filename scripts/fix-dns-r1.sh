set -e
R=/root/qianyu-build/rootfs
echo "== hosts/hostname before =="; cat $R/etc/hosts; cat $R/etc/hostname
echo "== qianyu refs to resolv =="; grep -rn "resolv.conf" $R/etc/qianyu $R/usr/lib/qianyu $R/usr/local/bin 2>/dev/null | head -20 || true
# backup leaked WSL file
cp $R/etc/resolv.conf /root/qianyu-build/wsl-resolv.conf.bak
# 1) standard Ubuntu symlink for systemd-resolved
rm -f $R/etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf $R/etc/resolv.conf
ls -la $R/etc/resolv.conf
# 2) restore standard /etc/hosts
cat > $R/etc/hosts <<'EOF'
127.0.0.1	localhost
127.0.1.1	qianyu

# The following lines are desirable for IPv6 capable hosts
::1     ip6-localhost ip6-loopback
fe00::0 ip6-localnet
ff00::0 ip6-mcastprefix
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters
EOF
cat $R/etc/hosts
# 3) DNS fallback drop-in for systemd-resolved
mkdir -p $R/etc/systemd/resolved.conf.d
cat > $R/etc/systemd/resolved.conf.d/10-qianyu-dns.conf <<'EOF'
[Resolve]
# qianyu: keep DHCP DNS from NetworkManager as primary,
# add domestic public DNS as automatic fallback when DHCP DNS fails.
FallbackDNS=223.5.5.5 119.29.29.29
EOF
cat $R/etc/systemd/resolved.conf.d/10-qianyu-dns.conf
# 4) ensure systemd-resolved and NetworkManager enabled
ls -la $R/etc/systemd/system/sysinit.target.wants/systemd-resolved.service $R/etc/systemd/system/multi-user.target.wants/NetworkManager.service