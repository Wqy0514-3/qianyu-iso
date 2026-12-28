#!/bin/bash
# 诊断：把 VM 的 VDI 克隆成 raw、抽出分区、读取 qianyu 日志
set -eu
ROOT=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
VB="/mnt/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"
"$VB" controlvm qianyu poweroff >/dev/null 2>&1 || true
sleep 4
"$VB" clonemedium disk "$ROOT/vm/qianyu/qianyu-disk.vdi" "$ROOT/lfs-cache/diag.raw" --format RAW >/dev/null 2>&1
dd if="$ROOT/lfs-cache/diag.raw" of=/root/qianyu-lfs/diag-part.img bs=1M skip=1 count=16383 status=none
echo "== session.log =="
debugfs -R "cat /var/log/qianyu/session.log" /root/qianyu-lfs/diag-part.img 2>/dev/null | tail -25
echo "== app.log =="
debugfs -R "cat /var/log/qianyu/app.log" /root/qianyu-lfs/diag-part.img 2>/dev/null | tail -15
rm -f "$ROOT/lfs-cache/diag.raw"
