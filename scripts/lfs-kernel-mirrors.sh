#!/bin/bash
# 测国内/海外内核镜像当前速度（8 秒采样，取前 8MB）
for u in \
 "https://mirrors.aliyun.com/linux-kernel/v6.x/linux-6.8.12.tar.xz" \
 "https://mirrors.tuna.tsinghua.edu.cn/kernel/v6.x/linux-6.8.12.tar.xz" \
 "https://mirrors.bfsu.edu.cn/kernel/v6.x/linux-6.8.12.tar.xz" \
 "https://mirrors.nju.edu.cn/kernel/v6.x/linux-6.8.12.tar.xz" \
 "https://mirrors.sjtug.sjtu.edu.cn/kernel/v6.x/linux-6.8.12.tar.xz" \
 "https://mirrors.cloud.tencent.com/kernel/v6.x/linux-6.8.12.tar.xz" ; do
  r=$(curl -s -o /dev/null --max-time 8 -r 0-8388607 -w "code=%{http_code} got=%{size_download} spd=%{speed_download}" "$u")
  echo "$u -> $r"
done