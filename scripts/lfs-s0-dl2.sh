#!/bin/bash
# 并行补齐 LFS 源码与 6.8 内核（8 并发，断点续传）
S=/root/qianyu-lfs/sources
cd "$S" || exit 1
grep -o '[^/]*$' wget-list.ustc | sort -u > names.txt
comm -23 names.txt <(ls -1 | sort) > todo.txt
echo "todo=$(wc -l < todo.txt)"
cat todo.txt | xargs -P 8 -I{} wget -c -q -T 30 -t 5 "https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/{}" 2>/dev/null
K=linux-6.8.12.tar.xz
[ -s "$K" ] || wget -c -q -T 30 -t 5 "https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/$K"
miss=0; while read -r n; do [ -s "$n" ] || miss=$((miss+1)); done < names.txt
echo "tarballs=$(ls -1 *.tar.* 2>/dev/null | wc -l) missing=$miss kernel=$(stat -c%s $K 2>/dev/null) total=$(du -sh . | cut -f1)"