#!/bin/bash
# NAT 模式下 WSL 直连各镜像测速
t() {
  local name="$1" url="$2"
  local out
  out=$(curl -s -o /dev/null -w "code=%{http_code} size=%{size_download} speed=%{speed_download}B/s t=%{time_total}s" --max-time 12 "$url")
  echo "$name: $out"
}
ip route | head -2
t ustc "https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/bash-5.2.32.tar.gz"
t kernel-cdn "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.8.12.tar.xz"
t gnu "https://ftp.gnu.org/gnu/bash/bash-5.2.32.tar.gz"
t aliyun-kernel "https://mirrors.aliyun.com/linux-kernel/v6.x/linux-6.8.12.tar.xz"