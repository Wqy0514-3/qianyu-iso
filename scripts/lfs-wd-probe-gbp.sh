#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/dl
cd "$D"
if [ ! -d gbinder-python ]; then
  timeout 90 git clone -q --depth 1 https://github.com/waydroid/gbinder-python.git gbinder-python && echo CLONE-OK || echo CLONE-FAIL
fi
ls gbinder-python 2>/dev/null | head -20
echo "--- setup.py ---"; sed -n 1,80p gbinder-python/setup.py 2>/dev/null
echo "--- waydroid tar contents ---"; tar -tzf waydroid-src.tar.gz | head -40
echo "--- img dl status ---"; cat /root/qianyu-lfs/sources/s6/waydroid/img/status.txt 2>/dev/null; ls -la /root/qianyu-lfs/sources/s6/waydroid/img/ 2>/dev/null