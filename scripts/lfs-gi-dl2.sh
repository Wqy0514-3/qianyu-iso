#!/bin/bash
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/dl
cd "$D"
rm -f pygobject-3.54.5.tar.gz
URL="https://pypi.tuna.tsinghua.edu.cn/simple/pygobject/"
curl -s --max-time 30 "$URL" -o /tmp/pyg-index.html
echo "index size: $(stat -c %s /tmp/pyg-index.html 2>/dev/null)"
grep -oE 'href="[^"]*pygobject-3\.54\.5\.tar\.gz[^"]*"' /tmp/pyg-index.html | head -3
LINK=$(grep -oE 'href="[^"]*pygobject-3\.54\.5\.tar\.gz[^"]*"' /tmp/pyg-index.html | head -1 | sed -E 's/^href="//; s/"$//; s/#.*$//')
echo "LINK=$LINK"
if [ -n "$LINK" ]; then
  case "$LINK" in
    http*) FULL="$LINK";;
    /*) FULL="https://pypi.tuna.tsinghua.edu.cn$LINK";;
    *) FULL="https://pypi.tuna.tsinghua.edu.cn/simple/pygobject/$LINK";;
  esac
  echo "FULL=$FULL"
  curl -fL --connect-timeout 15 --max-time 120 -o pygobject-3.54.5.tar.gz "$FULL" && ls -l pygobject-3.54.5.tar.gz && tar -tzf pygobject-3.54.5.tar.gz | head -3
fi