#!/bin/bash
D=/root/qianyu-lfs/sources/s6
tar -tf "$D/shared-mime-info-2.4.tar.bz2" | head -3
o=$(tar -tf "$D/shared-mime-info-2.4.tar.bz2" | grep -E 'meson_options.txt|meson.options' | head -1)
echo "optfile=$o"
[ -n "$o" ] && tar -xOf "$D/shared-mime-info-2.4.tar.bz2" "$o"
tar -tf "$D/shared-mime-info-2.4.tar.bz2" | grep -E 'configure$|meson.build$' | head -3