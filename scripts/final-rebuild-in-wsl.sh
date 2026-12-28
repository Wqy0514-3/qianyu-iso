#!/bin/bash
# WSL 中执行：后台再打包 squashfs 并生成 ISO
cd /root/qianyu-build
bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh repack > /root/qianyu-build/repack10.log 2>&1
R1=$?
bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh mkiso > /root/qianyu-build/mkiso16.log 2>&1
R2=$?
echo "DONE_EXIT=$R1,$R2" >> /root/qianyu-build/repack10.log
date >> /root/qianyu-build/repack10.log