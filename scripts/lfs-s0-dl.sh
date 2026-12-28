#!/bin/bash
# 用 USTC 镜像的扁平目录重新生成下载清单并下载（与旧任务并行，-c 断点续传不会冲突）
S=/root/qianyu-lfs/sources
cd "$S" || exit 1
: > wget-list.ustc
while read -r u; do
  [ -n "$u" ] || continue
  b=$(basename "$u")
  echo "https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/$b" >> wget-list.ustc
done < wget-list
wc -l wget-list.ustc
cat wget-list.ustc | xargs -P 4 -I{} wget -c -q -T 30 -t 3 {} 2>/dev/null
K=$(wget -q -T 15 -O - https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/ | grep -o 'linux-6\.8\.[0-9]*\.tar\.xz' | sort -V | tail -1)
[ -s "$S/$K" ] || wget -c -q -T 30 -t 3 "https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/$K"
echo "tarballs=$(ls "$S"/*.tar.* 2>/dev/null | wc -l) total=$(du -sh "$S" | cut -f1) kernel=$K size=$(stat -c%s "$S/$K" 2>/dev/null)"
missing=0; while read -r u; do b=$(basename "$u"); [ -s "$b" ] || { echo "MISSING $b"; missing=$((missing+1)); }; done < wget-list.ustc
echo "missing=$missing"