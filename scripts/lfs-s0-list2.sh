#!/bin/bash
for u in \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/wget-list \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/ \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/lfs-packages-12.2.tar \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.3/wget-list \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.3/ \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages/lfs-packages-12.2.tar \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages-12.2.tar \
  https://mirrors.ustc.edu.cn/lfs/lfs-packages-12.3.tar \
  https://www.linuxfromscratch.org/lfs/downloads/12.2/wget-list-systemd ; do
  code=$(wget --spider -S -T 8 -O /dev/null "$u" 2>&1 | awk '/HTTP\//{c=$2} END{print c}')
  echo "$code  $u"
done
echo "== dump root page"
wget -q -T 8 -O - https://mirrors.ustc.edu.cn/lfs/ 2>/dev/null | head -c 800