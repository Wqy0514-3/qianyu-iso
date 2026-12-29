#!/bin/bash
for r in waydroid/libglibutil waydroid/libgbinder waydroid/libgbinder-radio waydroid/gbinder-python; do
  echo "== $r"
  curl -s --max-time 20 "https://api.github.com/repos/$r/tags?per_page=4" | python3 -c "import json,sys; d=json.load(sys.stdin); print([t['name'] for t in d] if isinstance(d,list) else d)" 2>&1
done
echo "== waydroid tarball urls =="
for u in "https://api.github.com/repos/waydroid/waydroid/tarball/1.6.3" "https://github.com/waydroid/waydroid/archive/refs/tags/1.6.3.zip" "https://codeload.github.com/waydroid/waydroid/zip/refs/tags/1.6.3" "https://codeload.github.com/waydroid/waydroid/tar.gz/refs/heads/main"; do
  echo "$u -> $(curl -sIL --max-time 25 "$u" | grep -E '^HTTP/' | tail -1)"
done