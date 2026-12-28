#!/bin/bash
D=/root/qianyu-build/rootfs/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults
cp "$D" /root/qianyu-build/defaults.bak
grep -v "^Image=/usr/share/wallpapers" "$D" | cat -s > /tmp/d2
cp /tmp/d2 "$D"
cat "$D"