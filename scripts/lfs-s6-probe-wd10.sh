#!/bin/bash
L=/root/qianyu-lfs/lfs
M=$L/lib/modules/6.8.12-qianyu
echo "=== module count ==="
find $M -name '*.ko*' | wc -l
find $M -name '*.ko*' | sed "s|$M/||" | head -60
echo "=== config relevant ==="
grep -E '^CONFIG_(NETFILTER_XT_TARGET_MASQUERADE|NETFILTER_XT_TARGET_CHECKSUM|NETFILTER_XT_MATCH_STATE|IP_NF_TARGET_MASQUERADE|NETFILTER_XTABLES|NF_TABLES|IP_NF_IPTABLES|NETFILTER_XT_TARGET_NFLOG|NF_CONNTRACK|VETH|BRIDGE|DUMMY|TUN|ANDROID_BINDER_DEVICES)' $L/boot/config-6.8.12-qianyu
echo "=== modules.dep ==="
ls $M/modules.dep 2>/dev/null && head -5 $M/modules.dep
echo "=== py dbus / gi ==="
ls $L/usr/lib/python3.12/site-packages | grep -iE 'dbus|gi|gbinder|cython' 
echo "=== audio ==="
ls $L/usr/bin | grep -iE 'pulse|pipewire|pactl' | head
echo "=== mesa / egl ==="
ls $L/usr/lib | grep -iE 'EGL|GLES|gbm|vulkan|drm' | head -20