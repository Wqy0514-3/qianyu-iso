#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/dl
rm -rf /tmp/wdi; mkdir -p /tmp/wdi
tar -xzf $D/libglibutil-src.tar.gz -C /tmp/wdi
echo "=== glibutil Makefile ==="
grep -nE 'PREFIX|LIBDIR|INSTALL|install:|install ' /tmp/wdi/libglibutil/Makefile | head -30
echo "=== iptables installed? ==="
ls -la /root/qianyu-lfs/lfs/usr/sbin/ | grep -E 'iptables|xtables' | head
ls /root/qianyu-lfs/lfs/usr/lib/xtables 2>/dev/null | head -5
echo "=== log iptables lines ==="
grep -n 'iptables' /root/qianyu-lfs/logs/s4-wd1-inner.log | head -20
ls -la /root/qianyu-lfs/lfs/usr/local/bin /root/qianyu-lfs/lfs/usr/local/lib 2>/dev/null | head