#!/bin/bash
# 离线读取虚拟机磁盘中的 qianyu 日志（诊断用）：用 vdi2raw.py 转 raw，e2fsck 修复副本后用 debugfs 读取
set -e
D=/root/qianyu-lfs/diag
rm -rf "$D"; mkdir -p "$D"
python3 /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/vdi2raw.py /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/vm/qianyu/qianyu-disk.vdi "$D/full.raw" | tail -1
dd if="$D/full.raw" of="$D/part.raw" bs=1M skip=1 conv=sparse status=none
rm -f "$D/full.raw"
e2fsck -fy "$D/part.raw" >/dev/null 2>&1 || true
P="$D/part.raw"
echo "=== wine.log (tail 40) ==="
debugfs -R "cat /var/log/qianyu/wine.log" "$P" 2>/dev/null | tail -40
echo "=== session.log (tail 30) ==="
debugfs -R "cat /var/log/qianyu/session.log" "$P" 2>/dev/null | tail -30
echo "=== 应用目录 ==="
debugfs -R "ls -l /root/.local/share/qianyu/apps" "$P" 2>/dev/null | head -6
debugfs -R "ls -l /root/.local/share/qianyu/desktop" "$P" 2>/dev/null | head -6
echo "=== 已安装日志目录 ==="
debugfs -R "ls -l /var/log/qianyu" "$P" 2>/dev/null | head -12