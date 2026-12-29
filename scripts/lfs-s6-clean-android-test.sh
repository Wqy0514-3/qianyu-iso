#!/bin/bash
set -eu
L=/root/qianyu-lfs/lfs
S=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
bash "$S/scripts/lfs-sync-systemfiles.sh" >/dev/null
# 清理仅用于虚拟机联调的临时钩子与测试文件
rm -f "$L/etc/qianyu/demo-android" "$L/root/android-test.sh" "$L/root/wd-test-qr.apk" "$L/root/wd-test-calc.apk" "$L/root/wd-test.apk" "$L/root/logcat-full.txt" "$L/root/logcat-crash.txt"
rm -rf "$L/root/.local/share/qianyu/apps" "$L/root/.local/share/qianyu/desktop" "$L/var/lib/waydroid" "$L/var/log/qianyu/android-test.log" "$L/var/log/qianyu/android.log"
mkdir -p "$L/var/log/qianyu"
echo "--- hooks"; ls -la "$L/etc/qianyu" "$L/root" | head -30
echo "--- manual"; grep -n "安卓应用（.apk）" "$L/usr/share/qianyu/docs/02-使用教程.md"
echo "--- qianyu-apk"; sha256sum "$L/usr/bin/qianyu-apk" "$S/system-files/usr/bin/qianyu-apk"
echo "--- android init"; grep -n "multi_windows" "$L/usr/bin/qianyu-android-init"
echo "--- waydroid patch"; grep -n "policy_control\|qianyu:" "$L/usr/lib/waydroid/tools/actions/app_manager.py" | head