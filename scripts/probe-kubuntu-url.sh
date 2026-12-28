#!/bin/bash
for u in \
 "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://mirrors.ustc.edu.cn/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://mirrors.aliyun.com/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://cdimage.ubuntu.com/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-releases/24.04.5/kubuntu-24.04.5-desktop-amd64.iso"; do
  echo "== $u"
  curl -sIL --max-time 15 "$u" 2>&1 | grep -i -E '^HTTP/|^content-length' | tail -3
done
echo "== generic net check"
curl -sI --max-time 10 https://www.baidu.com 2>&1 | head -2