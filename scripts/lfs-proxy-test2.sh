#!/bin/bash
# 经橘子加速器本地 SOCKS5（1086）测试：mirrored 模式下 WSL 可直接访问 127.0.0.1
P="socks5h://pidun:YhzjW8r2x_2018@127.0.0.1:1086"
echo "== socks5 google:"
curl -s -o /dev/null -w "code=%{http_code} time=%{time_total}s\n" --max-time 25 -x "$P" https://www.google.com/generate_204 || echo FAIL
echo "== socks5 github api:"
curl -s -o /dev/null -w "code=%{http_code} time=%{time_total}s\n" --max-time 25 -x "$P" https://api.github.com || echo FAIL
echo "== socks5 ustc (10s限速测速):"
curl -s -o /dev/null -w "code=%{http_code} speed=%{speed_download}B/s size=%{size_download}\n" --max-time 10 -x "$P" https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/bash-5.2.32.tar.gz || echo FAIL
echo "== direct ustc:"
curl -s -o /dev/null -w "code=%{http_code} speed=%{speed_download}B/s\n" --max-time 8 https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/wget-list || echo FAIL