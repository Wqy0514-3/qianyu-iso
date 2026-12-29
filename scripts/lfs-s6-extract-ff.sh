#!/bin/bash
L=/root/qianyu-lfs/lfs
D=/root/qianyu-lfs/sources/s6
dpkg-deb -x "$D/firefox-esr_bw.deb" "$L"
echo "== extracted =="
ls -l "$L/usr/bin/firefox" "$L/usr/bin/firefox-esr" 2>&1
file "$L/usr/bin/firefox" "$L/usr/bin/firefox-esr" 2>/dev/null
head -c 200 "$L/usr/bin/firefox"; echo
ls "$L/usr/lib/firefox-esr" | head -8
du -sh "$L/usr/lib/firefox-esr"
cat "$L/usr/lib/firefox-esr/application.ini" | head -12