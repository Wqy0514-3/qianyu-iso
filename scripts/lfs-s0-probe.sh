#!/bin/bash
# qianyu LFS 阶段0：环境探测与工作区初始化
set -u
echo "== host =="; uname -a; nproc; free -h | head -2; df -h /root | tail -1
echo "== tools =="
for t in wget curl tar xz bzip2 gzip gcc make gawk m4 bison texinfo patch perl python3 git rsync; do
  printf '%-8s %s\n' "$t" "$(command -v $t 2>/dev/null || echo MISSING)"
done
echo "== /bin/sh -> $(readlink -f /bin/sh)"
echo "== network probes (5s timeout each) =="
for u in https://mirrors.ustc.edu.cn/lfs/ https://mirrors.tuna.tsinghua.edu.cn/lfs/ https://ftp.gnu.org/gnu/ https://mirrors.kernel.org/gnu/ https://cdn.kernel.org/; do
  code=$(curl -s -o /dev/null -m 8 -w '%{http_code}' "$u" 2>/dev/null)
  echo "$u -> ${code:-fail}"
done
echo "== workspace =="
mkdir -p /root/qianyu-lfs/{sources,patch,logs,build,tools,bin}
ls -ld /root/qianyu-lfs/*