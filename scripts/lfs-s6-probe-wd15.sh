#!/bin/bash
for r in sailfishos/libglibutil sailfishos/gbinder-python sailfishos/libgbinder sailfishos/libgbinder-radio; do
  echo "== $r"
  curl -s --max-time 20 "https://api.github.com/repos/$r/tags?per_page=3" | python3 -c "import json,sys; d=json.load(sys.stdin); print([t['name'] for t in d] if isinstance(d,list) else d)" 2>&1
done
echo "== waydroid tarball GET =="
curl -s --max-time 25 -o /tmp/wdt.tgz -w "%{http_code} %{size_download}\n" -L "https://codeload.github.com/waydroid/waydroid/tar.gz/refs/tags/1.6.3"; head -c 200 /tmp/wdt.tgz | strings | head -3
curl -s --max-time 20 "https://api.github.com/repos/waydroid/waydroid/tags?per_page=3" | head -c 300; echo
echo "== waydroid git ls-remote with timeout =="
timeout 25 git ls-remote --tags https://github.com/waydroid/waydroid.git 2>&1 | tail -3
echo "rc=$?"