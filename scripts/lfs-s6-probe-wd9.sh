#!/bin/bash
G=https://raw.githubusercontent.com/waydroid/waydroid/1.6.3
echo "=== debian/control ==="; curl -s --max-time 20 $G/debian/control
echo "=== lxc.py ==="; curl -s --max-time 20 $G/tools/helpers/lxc.py | head -120
echo "=== config_base ==="; curl -s --max-time 20 $G/data/configs/config_base | head -80
echo "=== config_3 ==="; curl -s --max-time 20 $G/data/configs/config_3 | head -60
echo "=== modules xt ==="; ls /root/qianyu-lfs/lfs/lib/modules/6.8.12-qianyu/kernel/net/netfilter/ 2>/dev/null | grep -E 'xt_(CHECKSUM|MASQUERADE|mark|addrtype|connmark|state|policy)|nf_nat|nf_tables|ip_tables' | head -20; ls /root/qianyu-lfs/lfs/lib/modules/6.8.12-qianyu/kernel/net/ipv4/netfilter/ 2>/dev/null | head -20