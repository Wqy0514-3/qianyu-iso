#!/bin/bash
# 内核 6.8.12 分片并行下载（单连接被限速 ~500KB/s，8 路聚合 ~4MB/s）
set -u
cd /root/qianyu-lfs/sources || exit 1
LOG=/root/qianyu-lfs/logs/kernel-dl.log
: > "$LOG"
K=linux-6.8.12.tar.xz
URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/$K"
ALT="https://mirrors.edge.kernel.org/pub/linux/kernel/v6.x/$K"
SIZE=$(curl -sI --max-time 20 "$URL" | awk 'tolower($1)=="content-length:" {gsub(/\r/,"",$2); print $2; exit}')
if [ -z "${SIZE:-}" ]; then SIZE=$(curl -sI --max-time 20 "$ALT" | awk 'tolower($1)=="content-length:" {gsub(/\r/,"",$2); print $2; exit}'); fi
echo "size=$SIZE" >> "$LOG"
[ -z "${SIZE:-}" ] && { echo "no size"; exit 1; }
rm -f "$K" "$K".part* 
CH=16777216   # 16MB
DIR=/root/qianyu-lfs/sources/.kparts
rm -rf "$DIR"; mkdir -p "$DIR"
n=$(( (SIZE + CH - 1) / CH ))
seq 0 $((n-1)) > /tmp/kchunks.txt
dl_chunk() {
  i="$1"; s=$((i*16777216)); e=$((s+16777215)); [ $e -ge $SIZE ] && e=$((SIZE-1))
  want=$((e-s+1)); f="$DIR/part.$(printf '%03d' "$i")"
  for try in 1 2 3 4 5; do
    got=$(stat -c%s "$f" 2>/dev/null || echo 0)
    [ "$got" = "$want" ] && return 0
    for u in "$URL" "$ALT"; do
      curl -s --max-time 120 -r $s-$e -o "$f" "$u"
      got=$(stat -c%s "$f" 2>/dev/null || echo 0)
      [ "$got" = "$want" ] && return 0
    done
    sleep 2
  done
  echo "CHUNK-FAIL $i" >> "$LOG"
  return 1
}
export -f dl_chunk
export DIR URL ALT SIZE LOG
cat /tmp/kchunks.txt | xargs -P 8 -I{} bash -c 'dl_chunk "$@"' _ {}
# 合并
cat "$DIR"/part.* > "$K" 2>/dev/null
GOT=$(stat -c%s "$K")
echo "merged=$GOT want=$SIZE" >> "$LOG"
if [ "$GOT" = "$SIZE" ] && tar -tJf "$K" > /dev/null 2>&1; then
  echo "KERNEL-OK" >> "$LOG"; rm -rf "$DIR"
else
  echo "KERNEL-BAD" >> "$LOG"
fi
cat "$LOG"