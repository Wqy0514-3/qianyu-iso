#!/bin/bash
for r in mer-hybris/libglibutil mer-hybris/libgbinder mer-hybris/libgbinder-radio mer-hybris/python3-gbinder; do
  echo "== $r"
  curl -s --max-time 20 "https://api.github.com/repos/$r/tags?per_page=6" | head -c 400; echo
done
echo "== pypi =="
curl -s --max-time 20 https://pypi.org/pypi/Cython/json | python3 -c "import json,sys; d=json.load(sys.stdin); print('cython',d['info']['version'])" 2>&1
curl -s --max-time 20 https://pypi.org/pypi/dbus-python/json | python3 -c "import json,sys; d=json.load(sys.stdin); print('dbus-python',d['info']['version'])" 2>&1
echo "== netfilter =="
curl -sI --max-time 20 https://www.netfilter.org/projects/iptables/files/iptables-1.8.11.tar.xz | head -1
echo "== codeload =="
for u in https://github.com/mer-hybris/libglibutil/archive/refs/heads/master.tar.gz https://github.com/lxc/lxc/releases/download/v6.0.6/lxc-6.0.6.tar.gz https://github.com/waydroid/waydroid/archive/refs/tags/1.6.3.tar.gz; do
  echo "$u -> $(curl -sIL --max-time 25 "$u" | grep -E '^HTTP/' | tail -1)"
done