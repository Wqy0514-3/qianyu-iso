#!/bin/bash
for u in https://github.com/mer-hybris/libglibutil https://github.com/mer-hybris/python3-gbinder https://github.com/mer-hybris/python-gbinder https://github.com/sailfishos-flatpak/libglibutil https://github.com/waydroid/libglibutil; do
  echo "$u -> $(curl -sIL --max-time 20 "$u" | grep -iE '^location:|^HTTP/' | tr '\n' ' ' | tail -c 200)"
done
for u in https://codeload.github.com/waydroid/waydroid/tar.gz/refs/tags/1.6.3 https://github.com/waydroid/waydroid/archive/refs/tags/v1.6.3.tar.gz https://github.com/waydroid/waydroid/archive/refs/tags/1.5.4.tar.gz; do
  echo "$u -> $(curl -sIL --max-time 20 "$u" | grep -E '^HTTP/' | tail -1)"
done
echo "== search api =="
curl -s --max-time 20 "https://api.github.com/search/repositories?q=libglibutil+in:name" | python3 -c "import json,sys; d=json.load(sys.stdin); print([(x['full_name'],x['stargazers_count']) for x in d.get('items',[])[:8]])" 2>&1
curl -s --max-time 20 "https://api.github.com/search/repositories?q=python3-gbinder+OR+python-gbinder+in:name" | python3 -c "import json,sys; d=json.load(sys.stdin); print([(x['full_name'],x['stargazers_count']) for x in d.get('items',[])[:10]])" 2>&1