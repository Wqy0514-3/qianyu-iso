#!/bin/bash
# 测试 cdn.kernel.org 多线程分片下载聚合速度（每片 2MB，共 4 路）
U="https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.8.12.tar.xz"
for i in 0 1 2 3; do
  s=$((i*2000000)); e=$((s+1999999))
  curl -s -o /dev/null --max-time 10 -r $s-$e -w "part$i code=%{http_code} got=%{size_download} spd=%{speed_download}\n" "$U" &
done
wait