#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "=== module / loop ==="
grep -E '^CONFIG_(BLK_DEV_LOOP|ANDROID_BINDER_DEVICES|IKCONFIG|MODULES)=' $L/boot/config-6.8.12-qianyu
ls $L/lib/modules 2>/dev/null
echo "=== tools2 ==="
for t in bison flex gperf gettext msgfmt perl pygmentize cython cython3 rustc; do
  p=$(ls $L/usr/bin/$t 2>/dev/null | head -1); echo "$t: ${p:-NO}"
done
echo "=== python headers ==="
ls $L/usr/include/python3.12/Python.h 2>/dev/null || echo NO-Python.h
echo "=== net github ==="
curl -s --max-time 20 https://api.github.com/repos/waydroid/waydroid/releases/latest | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('tag_name'), [a['name'] for a in d.get('assets',[])][:6])" 2>&1
echo "=== net sourceforge HEAD ==="
curl -sIL --max-time 25 "https://sourceforge.net/projects/waydroid/files/images/system/lineage/waydroid_x86_64/" | head -3
echo "=== sf listing ==="
curl -s --max-time 30 "https://sourceforge.net/projects/waydroid/rss?path=/images" | grep -oE '<title><!\[CDATA\[[^]]+' | head -20
echo "=== ls images dir local ==="
ls -la /root/qianyu-lfs/lfs-cache/ 2>/dev/null | head -20
ls -la /root/qianyu-build/wd-img 2>/dev/null