#!/bin/bash
# 阶段1 验收 + 启动阶段2 前检查
LFS=/root/qianyu-lfs/lfs
echo "== stage1 markers:"; ls $LFS/.stage1/
echo "== log tail:"; tail -4 /root/qianyu-lfs/logs/s1-toolchain.log
echo "== tools/bin:"; ls $LFS/tools/bin | grep -E 'gcc$|g\+\+$|^x86_64-lfs-linux-gnu-(ld|as|ar)$'
echo "== gcc version:"; $LFS/tools/bin/x86_64-lfs-linux-gnu-gcc --version | head -1
echo "== LFS/usr:"; ls $LFS/usr/lib | grep -E '^libc|^ld-linux|^libstdc' | head; ls -l $LFS/lib64/ | head -4
echo "== headers:"; ls $LFS/usr/include | head -5; echo "count=$(ls $LFS/usr/include | wc -l)"
echo "== sizes:"; du -sh $LFS/tools $LFS/usr 2>/dev/null