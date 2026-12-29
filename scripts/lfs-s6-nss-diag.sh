#!/bin/bash
cd /root/qianyu-lfs/lfs/build/s6/nss/nss-3.134/nss || exit 1
echo "== top =="; ls | head -20
echo "== dist =="; ls dist 2>/dev/null
echo "== find Release =="; find . -maxdepth 3 -type d -name 'Release' -o -maxdepth 3 -type d -name 'Debug' | head
echo "== tail log =="; tail -30 /root/qianyu-lfs/lfs/tmp/ch8-s6-nss.log | head -30
echo "== libs =="; ls dist/Release/lib 2>/dev/null | head -10