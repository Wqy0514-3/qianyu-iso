#!/bin/bash
B=/root/qianyu-build
echo "== squashfs /etc/hostname:"; unsquashfs -cat $B/iso_tree/casper/filesystem.squashfs etc/hostname 2>/dev/null
echo "== squashfs passwd uid>=1000:"; unsquashfs -cat $B/iso_tree/casper/filesystem.squashfs etc/passwd 2>/dev/null | awk -F: '$3>=1000 && $3<65000 {print $1,$3,$6,$7}'
echo "== squashfs casper.conf:"; unsquashfs -cat $B/iso_tree/casper/filesystem.squashfs etc/casper.conf 2>/dev/null | grep -v '^#' | grep -v '^$'
echo "== firstboot:"; cat $B/rootfs/usr/lib/qianyu/qianyu-firstboot.sh | head -60
echo "== qianyu.service / firstboot caller:"
grep -rn 'qianyu-firstboot\|hostname' $B/rootfs/etc/systemd/system/*.service $B/rootfs/etc/systemd/system/*/*.service 2>/dev/null | head -10
ls $B/rootfs/etc/systemd/system/multi-user.target.wants/ 2>/dev/null | grep -i 'qianyu\|sddm\|display'