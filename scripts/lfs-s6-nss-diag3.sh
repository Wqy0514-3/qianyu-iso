#!/bin/bash
cd /root/qianyu-lfs/lfs/build/s6/nss/nss-3.134/nss || exit 1
echo "== find so =="; find . -name 'libnss3.so*' | head -10
echo "== find nss.h =="; find . -name 'nss.h' | head -5
echo "== out dirs =="; ls out; ls out/Release | wc -l; ls out/Release | grep -E '\.so|bin|include' | head
echo "== build.sh args in use =="; grep -nE 'target|all|nss_build_all|DEFAULT' build.sh | head -20
echo "== log head =="; head -20 /root/qianyu-lfs/lfs/tmp/ch8-s6-nss.log