#!/bin/bash
# 清理 WSL 构建目录里不再需要的旧中间产物（保留 rootfs 与 iso_tree 以便以后继续改包）
B=/root/qianyu-build
cd $B || exit 1
rm -f base.iso
rm -f repack.log repack[1-9].log mkiso*.log unsquash.log chroot-setup.log drivers-install.log drivers-run.out squashfs.info
rm -f iso_tree/casper/filesystem.squashfs.new iso_tree/casper/filesystem.size.new
rm -rf rootfs/tmp/* rootfs/var/cache/apt/archives/*.deb rootfs/var/lib/apt/lists/* 2>/dev/null
df -h / | tail -1
du -sh $B/* 2>/dev/null | sort -h | tail -6