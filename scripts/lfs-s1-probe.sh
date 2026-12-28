#!/bin/bash
# 阶段1 前置探测：宿主工具、磁盘、内存、LFS 目录状态
echo "== host tools"
for t in make gcc g++ ld as bison gawk m4 texinfo makeinfo python3 perl patch tar xz bzip2 gzip find awk sed grep diff flex gperf rustc cargo chroot mount; do
  printf "%-10s %s\n" "$t" "$(command -v $t 2>/dev/null || echo MISSING)"
done
gcc --version | head -1; ld --version | head -1; make --version | head -1
echo "== disk"; df -h /root /root/qianyu-lfs 2>/dev/null
echo "== mem"; free -m | head -2; nproc
echo "== lfs dir"; ls -la /root/qianyu-lfs/ 2>/dev/null
echo "== existing lfs dirs"; ls -la /root/qianyu-lfs/lfs 2>/dev/null | head; ls -la /root/qianyu-lfs/tools 2>/dev/null | head
echo "== wsl conf"; cat /etc/wsl.conf 2>/dev/null; cat /etc/os-release | head -3