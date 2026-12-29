#!/bin/bash
ls -la /usr/lib/x86_64-linux-gnu/ | grep -E "Fcitx5|libime|libIMECore" | head
echo "== ldconfig rc =="
ldconfig; echo "rc=$?"
echo "== cache =="
ldconfig -p 2>/dev/null | grep -cE "libFcitx5|libime|libIMECore"
ldconfig -p 2>/dev/null | grep -E "libFcitx5Utils|libIMECore" | head -3
echo "== conf =="
cat /etc/ld.so.conf; ls /etc/ld.so.conf.d/; cat /etc/ld.so.conf.d/* 2>/dev/null