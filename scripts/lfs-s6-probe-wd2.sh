#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "=== kernel config ==="
for k in CONFIG_ANDROID_BINDERFS CONFIG_ANDROID_BINDER_IPC CONFIG_NAMESPACES CONFIG_UTS_NS CONFIG_IPC_NS CONFIG_PID_NS CONFIG_NET_NS CONFIG_USER_NS CONFIG_CGROUPS CONFIG_MEMCG CONFIG_OVERLAY_FS CONFIG_LOOP CONFIG_VETH CONFIG_BRIDGE CONFIG_NETFILTER CONFIG_NF_NAT CONFIG_IP_NF_NAT CONFIG_BINFMT_MISC CONFIG_SECCOMP CONFIG_SECCOMP_FILTER CONFIG_CGROUP_DEVICE CONFIG_CGROUP_FREEZER CONFIG_POSIX_MQUEUE; do
  v=$(grep -E "^$k=" $L/usr/src/linux/.config 2>/dev/null | head -1)
  echo "$k -> ${v:-MISSING}"
done
echo "=== tools ==="
for t in gcc g++ make pkg-config python3 meson ninja cmake go rustc cargo git curl wget bzip2 unzip zip patch; do
  p=$(ls $L/usr/bin/$t $L/usr/bin/$t-3* 2>/dev/null | head -1)
  echo "$t: ${p:-NO}"
done
echo "=== python ver ==="
$L/usr/bin/python3 --version 2>&1
echo "=== pkgconfig libs ==="
ls $L/usr/lib/pkgconfig $L/usr/lib/x86_64-linux-gnu/pkgconfig $L/usr/share/pkgconfig 2>/dev/null | grep -iE 'glib|gbm|cap|seccomp|dbus|systemd|wayland|pixman|protobuf' | sort -u | head -40
echo "=== lib files ==="
ls $L/usr/lib $L/usr/lib/x86_64-linux-gnu 2>/dev/null | grep -iE '^lib(glib|gio|gobject|seccomp|cap|dbus|protobuf|gbm|lxc)' | sort -u | head -40
echo "=== existing waydroid? ==="
ls $L/usr/bin | grep -iE 'waydroid|lxc|gbinder|binder' || echo none
ls -d $L/usr/share/waydroid* $L/etc/waydroid* $L/var/lib/waydroid* 2>/dev/null || echo no-dirs
echo "=== /etc/waydroid /usr/share ==="
ls $L/usr/share | grep -iE 'waydroid|android' || echo none
echo "=== python site ==="
ls $L/usr/lib/python3*/site-packages 2>/dev/null | head -30
echo "=== disk ==="
df -h /root/qianyu-lfs | tail -1
echo "=== sources dir ==="
ls /root/qianyu-lfs/sources | head -30
ls /root/qianyu-lfs/sources/s6 2>/dev/null
echo "=== systemd ==="
ls $L/lib/systemd/systemd 2>/dev/null && $L/lib/systemd/systemd --version 2>/dev/null | head -1
echo "=== lfs binaries /usr/bin count ==="
ls $L/usr/bin | wc -l