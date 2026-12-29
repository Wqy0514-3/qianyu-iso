#!/bin/bash
cd /root/qianyu-lfs/lfs/build/s6/nss/nss-3.134 || exit 1
ls
echo "== dist =="; find dist -maxdepth 2 | head -20
echo "== log errors =="; grep -nE 'FAILED|error:|ninja: build stopped|Stop' /root/qianyu-lfs/lfs/tmp/ch8-s6-nss.log | head -10
echo "== log tail 80 lines before cp =="; grep -n "cp:" /root/qianyu-lfs/lfs/tmp/ch8-s6-nss.log | head -1
sed -n '820,880p' /root/qianyu-lfs/lfs/tmp/ch8-s6-nss.log | head -40
echo "== out/Release count =="; ls nss/out/Release | wc -l; ls nss/out/Release/lib*.so* 2>/dev/null | head