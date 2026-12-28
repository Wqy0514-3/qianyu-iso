#!/bin/bash
which wget python3 aria2c 2>&1
for u in \
 "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://mirrors.ustc.edu.cn/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://mirrors.aliyun.com/ubuntu-cdimage/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso" \
 "https://cdimage.ubuntu.com/kubuntu/releases/24.04.5/release/kubuntu-24.04.5-desktop-amd64.iso"; do
  echo "== $u"
  wget --spider --server-response --timeout=15 "$u" 2>&1 | grep -i -E 'HTTP/|Content-Length|Length' | tail -3
done