#!/bin/bash
# 离线读取虚拟机磁盘中的安卓联调日志（虚拟机需先关机）
set -e
D=/root/qianyu-lfs/diag
rm -rf "$D"; mkdir -p "$D"
python3 /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/vdi2raw.py /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/vm/qianyu/qianyu-disk.vdi "$D/full.raw" | tail -1
dd if="$D/full.raw" of="$D/part.raw" bs=1M skip=1 conv=sparse status=none
rm -f "$D/full.raw"
e2fsck -fy "$D/part.raw" >/dev/null 2>&1 || true
P="$D/part.raw"
for f in android-test.log waydroid-init.log waydroid-container.log waydroid-session.log android.log session.log waydroid.log; do
  echo "=============== /var/log/qianyu/$f ==============="
  debugfs -R "cat /var/log/qianyu/$f" "$P" 2>/dev/null | tail -120
done
echo "=============== desktop shortcuts ==============="
debugfs -R "ls -l /root/.local/share/qianyu/desktop" "$P" 2>/dev/null
echo "=============== apps ==============="
debugfs -R "ls -l /root/.local/share/qianyu/apps" "$P" 2>/dev/null
echo "=============== /var/lib/waydroid ==============="
debugfs -R "ls -l /var/lib/waydroid" "$P" 2>/dev/null