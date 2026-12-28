#!/bin/bash
# 通用 chroot 执行器：挂载虚拟文件系统 + /sources，进入 chroot 运行指定内部脚本，回收日志后卸载
# 用法：lfs-s4-chroot-run.sh <inner-script-basename> [tag]
set -u
LFS=/root/qianyu-lfs/lfs
LOGD=/root/qianyu-lfs/logs
SCRIPTS=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts
INNER="$1"
TAG="${2:-ch8}"
mkdir -p "$LOGD"
LOG="$LOGD/s4-run-$TAG.log"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

mountpoint -q "$LFS/dev" || mount -v --bind /dev "$LFS/dev" || exit 1
mkdir -p "$LFS/dev/pts"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts" || exit 1
mountpoint -q "$LFS/proc" || mount -vt proc proc "$LFS/proc" || exit 1
mountpoint -q "$LFS/sys" || mount -vt sysfs sysfs "$LFS/sys" || exit 1
mountpoint -q "$LFS/run" || mount -vt tmpfs tmpfs "$LFS/run" || exit 1
if [ ! -h "$LFS/dev/shm" ]; then
  mountpoint -q "$LFS/dev/shm" || mount -vt tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm" || exit 1
fi
mkdir -p "$LFS/sources"
mountpoint -q "$LFS/sources" || mount --bind /root/qianyu-lfs/sources "$LFS/sources" || exit 1

cp -v "$SCRIPTS/$INNER" "$LFS/tmp/$INNER"
chmod +x "$LFS/tmp/$INNER"
log "chroot 运行 $INNER …"
chroot "$LFS" /usr/bin/env -i HOME=/root TERM=xterm PATH=/usr/bin:/usr/sbin MAKEFLAGS=-j6 LC_ALL=POSIX /bin/bash "/tmp/$INNER"
rc=$?
cp -f "$LFS/tmp/s4-inner.log" "$LOGD/s4-$TAG-inner.log" 2>/dev/null
# 回收该批各步骤日志
mkdir -p "$LOGD/s4-$TAG"
cp -f "$LFS"/tmp/ch8-*.log "$LOGD/s4-$TAG/" 2>/dev/null
mkdir -p "$LOGD/s4-markers"; cp -f "$LFS"/tmp/ch8-*.done "$LOGD/s4-markers/" 2>/dev/null
tail -25 "$LOGD/s4-$TAG-inner.log" 2>/dev/null | tee -a "$LOG"
for m in "$LFS/dev/shm" "$LFS/dev/pts" "$LFS/dev" "$LFS/proc" "$LFS/sys" "$LFS/run" "$LFS/sources"; do
  mountpoint -q "$m" && umount -v "$m" >/dev/null 2>&1 || true
done
log "结束 rc=$rc"
exit $rc