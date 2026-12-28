#!/bin/bash
echo "== resolv.conf"; cat /etc/resolv.conf | grep -v '^#'
echo "== ip addr"; ip -br addr
echo "== route"; ip route
echo "== route table all"; ip rule | head -20
echo "== ping gw 192.168.31.1"; timeout 3 ping -c 1 -W 2 192.168.31.1 >/dev/null 2>&1 && echo OK || echo FAIL
echo "== ping 223.5.5.5"; timeout 3 ping -c 1 -W 2 223.5.5.5 >/dev/null 2>&1 && echo OK || echo FAIL
echo "== ping 172.19.0.1"; timeout 3 ping -c 1 -W 2 172.19.0.1 >/dev/null 2>&1 && echo OK || echo FAIL
echo "== getent google"; timeout 5 getent ahostsv4 www.google.com | head -2 || echo "DNS FAIL"
echo "== getent ustc"; timeout 5 getent ahostsv4 mirrors.ustc.edu.cn | head -2 || echo "DNS FAIL"
echo "== wget ustc 8s"; timeout 12 wget -4 -O /dev/null -T 8 https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/wget-list -S 2>&1 | tail -4
echo "== wget google 8s"; timeout 12 wget -4 -O /dev/null -T 8 https://www.google.com/generate_204 2>&1 | tail -3