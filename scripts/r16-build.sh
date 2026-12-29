#!/bin/bash
sed 's/qianyu-1\.1-amd64\.iso/qianyu-1.1-amd64-r16.iso/g' /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh > /root/qianyu-build/build-r16.sh
cd /root/qianyu-build || exit 1
bash build-in-wsl.sh repack > /root/qianyu-build/repack23.log 2>&1; echo "repack_rc=$?"
bash build-r16.sh mkiso > /root/qianyu-build/mkiso30.log 2>&1; echo "mkiso_rc=$?"
tail -3 /root/qianyu-build/mkiso30.log
ls -la /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/*.iso