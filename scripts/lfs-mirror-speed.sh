#!/bin/bash
# 经由橘子加速器 SOCKS5 测各 LFS 镜像下载速度（12 秒采样）
P="socks5h://pidun:YhzjW8r2x_2018@127.0.0.1:1086"
F="lfs-packages/12.2/bash-5.2.32.tar.gz"
K="https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.8.12.tar.xz"
t() {
  local name="$1" url="$2"
  local out
  out=$(curl -s -o /dev/null -w "code=%{http_code} size=%{size_download} speed=%{speed_download}B/s t=%{time_total}s" --max-time 12 -x "$P" "$url")
  echo "$name: $out"
}
t kernel.org "https://mirrors.kernel.org/$F"
t rackspace "https://mirror.rackspace.com/lfs/lfs-packages/12.2/bash-5.2.32.tar.gz"
t osuosl   "https://ftp.osuosl.org/pub/lfs/$F"
t ustc-http "http://mirrors.ustc.edu.cn/$F"
t kernel-cdn "$K"
t gnu      "https://ftp.gnu.org/gnu/bash/bash-5.2.32.tar.gz"