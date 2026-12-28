#!/bin/bash
# qianyu LFS 阶段 4 补充：kmod 33（第 8 章 8.49 漏做，补上；systemd 将基于它重编）
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }

log "===== kmod 补充构建开始 $(date) ====="
rm -rf /build/kmod; mkdir -p /build/kmod; cd /build/kmod || exit 1
tar -xf /sources/kmod-33.tar.xz || exit 1
cd kmod-33 || exit 1
./configure --prefix=/usr \
            --sysconfdir=/etc \
            --with-openssl \
            --with-xz \
            --with-zstd \
            --with-zlib \
            --disable-manpages > /tmp/ch8-kmod.log 2>&1 || { log "FAIL kmod configure"; tail -12 /tmp/ch8-kmod.log >> "$LOG"; exit 1; }
make >> /tmp/ch8-kmod.log 2>&1 && make install >> /tmp/ch8-kmod.log 2>&1 || { log "FAIL kmod build"; tail -12 /tmp/ch8-kmod.log >> "$LOG"; exit 1; }
for target in depmod insmod modinfo modprobe rmmod; do
  ln -sfv ../bin/kmod /usr/sbin/$target
  rm -fv /usr/bin/$target
done >> /tmp/ch8-kmod.log 2>&1
touch /tmp/ch8-kmod.done
rm -rf /build/kmod
log "DONE  kmod"
log "===== kmod 完成 $(date) ====="