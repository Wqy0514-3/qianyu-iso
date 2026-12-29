#!/bin/bash
curl -s --max-time 30 https://mirrors.tuna.tsinghua.edu.cn/debian/pool/main/x/xcb-imdkit/ | grep -oE 'href="[^"]+amd64\.deb"' | sed 's/href="//;s/"//' | sort -u | head