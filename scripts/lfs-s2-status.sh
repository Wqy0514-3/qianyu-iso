#!/bin/bash
echo "== s2 log:"; tail -12 /root/qianyu-lfs/logs/s2-ch6.log 2>/dev/null
echo "== markers:"; ls /root/qianyu-lfs/lfs/.stage2/ 2>/dev/null | tr '\n' ' '; echo
n=$(ls /root/qianyu-lfs/lfs/.stage2/ 2>/dev/null | wc -l); echo "done steps: $n / 17"
cur=$(tail -1 /root/qianyu-lfs/logs/s2-ch6.log 2>/dev/null); echo "last: $cur"