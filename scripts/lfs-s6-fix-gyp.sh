#!/bin/bash
L=/root/qianyu-lfs/lfs
ls "$L/usr/lib/python3.12/site-packages" 2>/dev/null | head -5
mkdir -p "$L/usr/lib/python3.12/site-packages"
cp -a "$L/usr/lib/python3/dist-packages/gyp" "$L/usr/lib/python3/dist-packages/gyp_next-0.16.2.dist-info" "$L/usr/lib/python3.12/site-packages/"
chroot "$L" /usr/bin/python3 -c "import gyp; print(gyp.__file__)"