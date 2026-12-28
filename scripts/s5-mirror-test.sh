#!/bin/bash
for h in https://deb.debian.org/debian/ https://mirrors.kernel.org/debian/ https://ftp.debian.org/debian/ https://mirrors.tuna.tsinghua.edu.cn/debian/ https://mirrors.ustc.edu.cn/debian/ https://mirrors.aliyun.com/debian/ https://mirrors.cloud.tencent.com/debian/ https://mirror.rackspace.com/debian/ https://mirrors.edge.kernel.org/debian/ https://ftp.us.debian.org/debian/ https://ftp.hk.debian.org/debian/ https://deb.debian.org/debian/pool/main/c/cmake/; do
  r=$(curl -sI -4 -m 10 -o /dev/null -w "%{http_code} %{time_total}" "$h" 2>/dev/null)
  echo "$r  $h"
done