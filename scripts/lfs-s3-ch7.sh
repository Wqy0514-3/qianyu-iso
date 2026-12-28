#!/bin/bash
# qianyu LFS 阶段 3（宿主侧）：准备第 7 章 chroot 环境并进入
set -u
LFS=/root/qianyu-lfs/lfs
LOGD=/root/qianyu-lfs/logs
SCRIPTS=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts
mkdir -p "$LOGD"
LOG="$LOGD/s3-ch7.log"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }

log "===== 阶段3(第7章) 准备 $(date) ====="
# 7.5 目录结构
mkdir -pv "$LFS"/{boot,home,mnt,opt,srv}
mkdir -pv "$LFS"/etc/{opt,sysconfig}
mkdir -pv "$LFS"/lib/firmware
mkdir -pv "$LFS"/media/{floppy,cdrom}
mkdir -pv "$LFS"/usr/{,local/}{include,src}
mkdir -pv "$LFS"/usr/lib/locale
mkdir -pv "$LFS"/usr/local/{bin,lib,sbin}
mkdir -pv "$LFS"/usr/{,local/}share/{color,dict,doc,info,locale,man}
mkdir -pv "$LFS"/usr/{,local/}share/{misc,terminfo,zoneinfo}
mkdir -pv "$LFS"/usr/{,local/}share/man/man{1..8}
mkdir -pv "$LFS"/var/{cache,local,log,mail,opt,spool}
mkdir -pv "$LFS"/var/lib/{color,misc,locate}
ln -sfv /run "$LFS/var/run"
ln -sfv /run/lock "$LFS/var/lock"
install -dv -m 0750 "$LFS/root"
install -dv -m 1777 "$LFS/tmp" "$LFS/var/tmp"

# 7.3 虚拟文件系统
mkdir -pv "$LFS"/{dev,proc,sys,run}
mountpoint -q "$LFS/dev" || mount -v --bind /dev "$LFS/dev" || exit 1
mkdir -p "$LFS/dev/pts"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts" || exit 1
mountpoint -q "$LFS/proc" || mount -vt proc proc "$LFS/proc" || exit 1
mountpoint -q "$LFS/sys" || mount -vt sysfs sysfs "$LFS/sys" || exit 1
mountpoint -q "$LFS/run" || mount -vt tmpfs tmpfs "$LFS/run" || exit 1
if [ -h "$LFS/dev/shm" ]; then
  install -v -d -m 1777 "$LFS$(realpath /dev/shm)"
else
  mountpoint -q "$LFS/dev/shm" || mount -vt tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm" || exit 1
fi
# 源码目录（只读绑定）
mkdir -p "$LFS/sources"
mountpoint -q "$LFS/sources" || mount --bind /root/qianyu-lfs/sources "$LFS/sources" || exit 1

# 放入 chroot 内脚本并执行
cp -v "$SCRIPTS/lfs-s3-ch7-inner.sh" "$LFS/tmp/ch7-inner.sh"
chmod +x "$LFS/tmp/ch7-inner.sh"
log "进入 chroot 构建第 7 章…"
chroot "$LFS" /usr/bin/env -i HOME=/root TERM=xterm PATH=/usr/bin:/usr/sbin MAKEFLAGS=-j6 LC_ALL=POSIX /bin/bash /tmp/ch7-inner.sh
rc=$?
cp -v "$LFS/tmp/s3-inner.log" "$LOGD/s3-ch7-inner.log" 2>/dev/null
cat "$LOGD/s3-ch7-inner.log" 2>/dev/null | tail -20 | tee -a "$LOG"
if [ $rc -ne 0 ]; then
  log "chroot 构建失败 rc=$rc"; exit $rc
fi
# 卸载虚拟文件系统
for m in "$LFS/dev/shm" "$LFS/dev/pts" "$LFS/dev" "$LFS/proc" "$LFS/sys" "$LFS/run" "$LFS/sources"; do
  mountpoint -q "$m" && umount -v "$m" || true
done
log "===== 阶段3 第7章完成 $(date) ====="