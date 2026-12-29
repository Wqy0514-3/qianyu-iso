#!/bin/bash
for r in waydroid/waydroid mer-hybris/libglibutil mer-hybris/libgbinder mer-hybris/libgbinder-radio mer-hybris/python3-gbinder lxc/lxc seccomp/libseccomp; do
  echo "== $r"
  curl -s --max-time 20 "https://api.github.com/repos/$r/releases/latest" | python3 -c "import json,sys; d=json.load(sys.stdin); print('release:',d.get('tag_name'), [a['name'] for a in d.get('assets',[])][:4])" 2>&1
  curl -s --max-time 20 "https://api.github.com/repos/$r/tags?per_page=5" | python3 -c "import json,sys; d=json.load(sys.stdin); print('tags:',[t['name'] for t in d][:5])" 2>&1
done
echo "== waydroid repo tree (top) =="
curl -s --max-time 20 "https://api.github.com/repos/waydroid/waydroid/contents?ref=main" | python3 -c "import json,sys; d=json.load(sys.stdin); print([x['name'] for x in d])" 2>&1
echo "== waydroid requirements =="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/main/requirements.txt" 2>&1 | head -20
echo "== sf speed test =="
U="https://master.dl.sourceforge.net/project/waydroid/images/system/lineage/waydroid_x86_64/lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip?viasf=1"
curl -sIL --max-time 25 "$U" | grep -iE 'HTTP/|content-length|location' | head -8