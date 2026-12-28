#!/bin/bash
# LFS 阶段 0：补齐剩余源码包（经网络代理加速后），并下载 6.8.12 内核
set -u
cd /root/qianyu-lfs/sources || exit 1
LOG=/root/qianyu-lfs/logs/s0-dl3.log
: > "$LOG"
echo "[$(date +%T)] start, have $(ls -1 *.tar.* 2>/dev/null | wc -l) tarballs" >> "$LOG"

# 生成待下载 URL 列表（按 basename 比对）
: > /tmp/todo3_urls.txt
while IFS= read -r url; do
  [ -z "$url" ] && continue
  base="${url##*/}"
  if [ ! -s "$base" ]; then
    echo "$url" >> /tmp/todo3_urls.txt
  fi
done < wget-list
echo "[$(date +%T)] todo urls: $(wc -l < /tmp/todo3_urls.txt)" >> "$LOG"

dl_one() {
  url="$1"
  base="${url##*/}"
  if [ -s "$base" ]; then return 0; fi
  ok=0
  for try in 1 2 3; do
    if wget -q -c --tries=2 --timeout=30 --waitretry=3 -O "$base" "$url"; then ok=1; break; fi
    sleep 2
  done
  if [ "$ok" = 1 ]; then echo "OK   $base $(stat -c%s "$base")" >> "$LOG"; else echo "FAIL $base $url" >> "$LOG"; fi
}
export -f dl_one
export LOG
cat /tmp/todo3_urls.txt | xargs -P 6 -I{} bash -c 'dl_one "$@"' _ {} 

# 内核 6.8.12
K=linux-6.8.12.tar.xz
if [ ! -s "$K" ]; then
  for kurl in \
    "https://cdn.kernel.org/pub/linux/kernel/v6.x/$K" \
    "https://mirrors.edge.kernel.org/pub/linux/kernel/v6.x/$K" \
    "https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/$K" ; do
    echo "[$(date +%T)] kernel try $kurl" >> "$LOG"
    if wget -q -c --tries=2 --timeout=30 -O "$K" "$kurl"; then echo "OK   $K $(stat -c%s "$K")" >> "$LOG"; break; fi
  done
fi

# 汇总
missing=""
while IFS= read -r url; do
  [ -z "$url" ] && continue
  base="${url##*/}"
  [ -s "$base" ] || missing="$missing $base"
done < wget-list
[ -s "$K" ] || missing="$missing $K"
echo "[$(date +%T)] DONE tarballs=$(ls -1 *.tar.* 2>/dev/null | wc -l) total=$(du -sh . | cut -f1)" >> "$LOG"
if [ -n "$missing" ]; then echo "[$(date +%T)] MISSING:$missing" >> "$LOG"; else echo "[$(date +%T)] ALL PRESENT" >> "$LOG"; fi