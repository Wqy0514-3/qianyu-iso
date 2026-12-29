#!/bin/bash
cd /root/qianyu-lfs/lfs/build/s6/nss/nss-3.134/nss/out/Release || exit 1
ls | head -20
echo "== lib =="; ls lib 2>/dev/null | head -20
echo "== include =="; ls include 2>/dev/null | head; ls include/nss 2>/dev/null | head -5
echo "== bin =="; ls bin 2>/dev/null | head -10
echo "== so list =="; ls lib/*.so* 2>/dev/null | head -12