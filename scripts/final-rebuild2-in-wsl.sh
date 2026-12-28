#!/bin/bash
cd /root/qianyu-build
echo "START $(date)" > /root/qianyu-build/repack11.log
bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh repack > /root/qianyu-build/repack11.log 2>&1
R1=$?
bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/build-in-wsl.sh mkiso > /root/qianyu-build/mkiso17.log 2>&1
R2=$?
echo "DONE_EXIT=$R1,$R2" >> /root/qianyu-build/repack11.log
date >> /root/qianyu-build/repack11.log