#!/bin/bash
for h in https://deb.debian.org/debian https://mirrors.kernel.org/debian https://mirrors.tuna.tsinghua.edu.cn/debian https://mirrors.ustc.edu.cn/debian https://mirrors.aliyun.com/debian; do
  printf '%s ' "$h"
  curl -s -o /dev/null -m 10 -w '%{http_code} %{time_total}\n' "$h/pool/main/libx/libxcb/" || echo fail
done