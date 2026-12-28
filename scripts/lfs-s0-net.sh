#!/bin/bash
for u in https://mirrors.ustc.edu.cn/lfs/ https://mirrors.tuna.tsinghua.edu.cn/lfs/ https://ftp.gnu.org/gnu/ https://mirrors.aliyun.com/ https://mirrors.cloud.tencent.com/ https://pypi.tuna.tsinghua.edu.cn/ http://deb.debian.org/debian/ https://mirrors.ustc.edu.cn/debian/; do
  if wget -q -T 8 -O /dev/null "$u" 2>/dev/null; then echo "OK   $u"; else echo "FAIL $u"; fi
done
echo "--- apt ping test"
timeout 25 apt-get update -o Acquire::http::Timeout=8 2>&1 | tail -3