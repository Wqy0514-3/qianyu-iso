#!/bin/bash
# qianyu LFS：内核 6.8.12-qianyu 微调重编：关闭早期 verbose 启动打印（开机只显示 qianyu）
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }

K=/build/kbuild
log "===== 内核微调重编开始 $(date) ====="
rm -rf "$K"; mkdir -p "$K"; cd "$K" || exit 1
tar -xf /sources/linux-6.8.12.tar.xz >> "$LOG" 2>&1 || { log "FAIL 解压"; exit 1; }
cd "$K/linux-6.8.12" || exit 1
cp -f /boot/config-6.8.12-qianyu .config || { log "FAIL 取配置"; exit 1; }
./scripts/config --disable X86_VERBOSE_BOOTUP --disable EARLY_PRINTK --disable EARLY_PRINTK_DBGP
make olddefconfig > "$K/cfg.log" 2>&1 || { log "FAIL olddefconfig"; exit 1; }
grep -E 'CONFIG_(X86_VERBOSE_BOOTUP|LOCALVERSION=|ANDROID_BINDER_IPC=)' .config | sed 's/^/  CFG /' >> "$LOG"
cp -f .config /boot/config-6.8.12-qianyu
make -j6 bzImage modules > /tmp/ch10-kernel.log 2>&1 || { log "FAIL 编译"; tail -15 /tmp/ch10-kernel.log >> "$LOG"; exit 1; }
make INSTALL_MOD_STRIP=1 modules_install >> /tmp/ch10-kernel.log 2>&1 || { log "FAIL modules_install"; exit 1; }
cp -f arch/x86/boot/bzImage /boot/vmlinuz-6.8.12-qianyu
cp -f System.map /boot/System.map-6.8.12-qianyu
/usr/sbin/depmod -a 6.8.12-qianyu >> "$LOG" 2>&1 || true
rm -rf "$K"
log "===== 内核微调重编完成 $(date) ====="