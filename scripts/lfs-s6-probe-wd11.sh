#!/bin/bash
for r in mer-hybris/libglibutil mer-hybris/libgbinder mer-hybris/libgbinder-radio mer-hybris/python3-gbinder; do
  echo "== $r"
  git ls-remote --tags "https://github.com/$r.git" 2>/dev/null | grep -v '\^{}' | awk '{print $2}' | sed 's|refs/tags/||' | sort -V | tail -4
done
echo "== pypi cython/dbus =="
curl -sI --max-time 20 https://pypi.org/simple/cython/ | head -1
curl -s --max-time 20 https://pypi.org/pypi/Cython/json | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['info']['version'])" 2>&1
echo "== netfilter iptables =="
curl -sI --max-time 20 https://www.netfilter.org/projects/iptables/files/iptables-1.8.11.tar.xz | head -1
curl -sI --max-time 20 https://www.netfilter.org/projects/iptables/files/latest.html | head -1
echo "== python3-gbinder setup =="
curl -s --max-time 20 https://raw.githubusercontent.com/mer-hybris/python3-gbinder/master/setup.py | head -60
echo "== libglibutil master? =="
curl -sI --max-time 20 https://github.com/mer-hybris/libglibutil/archive/refs/heads/master.tar.gz | head -1
echo "== lxc 6.0.6 asset =="
curl -sI --max-time 20 "https://github.com/lxc/lxc/releases/download/v6.0.6/lxc-6.0.6.tar.gz" | head -1