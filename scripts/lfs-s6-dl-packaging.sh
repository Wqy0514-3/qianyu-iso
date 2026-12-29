#!/bin/bash
B=https://mirrors.tuna.tsinghua.edu.cn/debian
D=/root/qianyu-lfs/sources/s6
L=/root/qianyu-lfs/lfs
f=$(curl -sL -m 25 "$B/pool/main/p/python-packaging/" | grep -oE 'python3-packaging_[^"]+_all\.deb' | sort -uV | tail -1)
echo "pick=$f"
curl -fL -m 90 -o "$D/packaging.deb" "$B/pool/main/p/python-packaging/$f" && echo got
dpkg-deb -x "$D/packaging.deb" "$L"
find "$L/usr/lib/python3" -maxdepth 4 -name 'packaging' -type d | head
mkdir -p "$L/usr/lib/python3.12/site-packages"
cp -a "$L"/usr/lib/python3/dist-packages/packaging "$L"/usr/lib/python3/dist-packages/packaging-*.dist-info "$L/usr/lib/python3.12/site-packages/" 2>/dev/null
chroot "$L" /usr/bin/python3 -c "import gyp, packaging; print('gyp ok')"