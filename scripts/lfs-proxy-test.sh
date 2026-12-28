#!/bin/bash
# 探测 WSL 是否能借助 Windows 上的橘子加速器（TUN 模式 / 本地端口）访问外网
echo "== env proxy: ${http_proxy:-none} ${https_proxy:-none}"
echo "== default route:"; ip route | head -3
echo "== host ip:"; ip route | awk '/default/ {print $3}'
timeout 12 wget -q -O /dev/null -T 10 https://www.google.com/generate_204 && echo "WSL->google DIRECT-OK(204)" || echo "WSL->google direct FAIL"
timeout 12 wget -q -O /dev/null -T 10 https://api.github.com && echo "WSL->api.github DIRECT-OK" || echo "WSL->api.github direct FAIL"
timeout 12 wget -q -O /dev/null -T 10 https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/wget-list && echo "WSL->ustc OK" || echo "WSL->ustc FAIL"