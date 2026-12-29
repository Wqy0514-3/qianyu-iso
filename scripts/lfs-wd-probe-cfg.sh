#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/dl
B=/tmp/wdb; rm -rf $B; mkdir -p $B
tar -xzf $D/lxc-6.0.6.tar.gz -C $B
tar -xJf $D/iptables-1.8.11.tar.xz -C $B
cd $B/lxc-6.0.6 && ./configure --help 2>/dev/null | grep -E '^  --(enable|disable|with|without)-' | head -50
echo "=== iptables ==="
cd $B/iptables-1.8.11 && ./configure --help 2>/dev/null | grep -E '^  --(enable|disable|with|without)-' | head -40
echo "=== lxc configure.ac deps ==="
grep -E 'PKG_CHECK_MODULES|AC_CHECK_LIB|AC_CHECK_HEADER' $B/lxc-6.0.6/configure.ac | head -40