#!/bin/bash
sed 's/qianyu-1\.1-amd64\.iso/qianyu-1.1-amd64-r15.iso/g' /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh > /root/qianyu-build/build-r15.sh
cd /root/qianyu-build || exit 1
bash /root/qianyu-build/build-r15.sh mkiso > /root/qianyu-build/mkiso29.log 2>&1
echo "mkiso_rc=$?"
tail -3 /root/qianyu-build/mkiso29.log
ls -la /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/*.iso