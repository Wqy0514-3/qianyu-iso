#!/bin/bash
echo "== ustc lfs index"
wget -q -T 10 -O - https://mirrors.ustc.edu.cn/lfs/ 2>/dev/null | grep -o 'href="[^"]*"' | head -20
echo "== ustc lfs-packages"
wget -q -T 10 -O - https://mirrors.ustc.edu.cn/lfs/lfs-packages/ 2>/dev/null | grep -o 'href="[^"]*"' | tail -15
echo "== ustc kernel v6.x"
wget -q -T 10 -O - https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/ 2>/dev/null | grep -o 'linux-6\.8\.[0-9]*\.tar\.xz' | sort -u | tail -5