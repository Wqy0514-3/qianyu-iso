#!/bin/bash
LFS=/root/qianyu-lfs/lfs
echo "== host log:"; tail -8 /root/qianyu-lfs/logs/s3-ch7.log 2>/dev/null
echo "== inner log:"; tail -12 $LFS/tmp/s3-inner.log 2>/dev/null
echo "== markers;" $(ls $LFS/tmp/ch7-*.done 2>/dev/null | wc -l) "/ 8"
echo "== mounts:"; mount | grep -c qianyu-lfs/lfs