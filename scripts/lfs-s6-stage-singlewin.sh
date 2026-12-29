#!/bin/bash
set -eu
L=/root/qianyu-lfs/lfs
S=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
cp -f "$S/system-files/usr/bin/qianyu-android-init" "$L/usr/bin/qianyu-android-init"
chmod 755 "$L/usr/bin/qianyu-android-init"
bash "$S/scripts/lfs-s6-patch-waydroid-immersive.sh"
grep -n -A12 "def launch" "$L/usr/lib/waydroid/tools/actions/app_manager.py" | head -20
bash "$S/scripts/lfs-s6-stage-android-test.sh"