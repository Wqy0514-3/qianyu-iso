#!/bin/bash
L=/root/qianyu-lfs/lfs
ls -d /usr/lib/python3/dist-packages/packaging* 2>&1
if [ -d /usr/lib/python3/dist-packages/packaging ]; then
  cp -a /usr/lib/python3/dist-packages/packaging /usr/lib/python3/dist-packages/packaging-*.dist-info "$L/usr/lib/python3.12/site-packages/" 2>/dev/null
fi
chroot "$L" /usr/bin/python3 -c "import gyp, packaging; print('gyp ok', gyp.__file__)"