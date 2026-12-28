#!/bin/bash
# 修复 2 个截断的源码包（e2fsprogs、groff），删除不需要的 6.10.5 内核，检查补丁文件
cd /root/qianyu-lfs/sources || exit 1
LOG=/root/qianyu-lfs/logs/s0-fix.log; : > "$LOG"

par_get() {  # $1=filename  $2=url
  f="$1"; url="$2"
  rm -f "$f"
  SIZE=$(curl -sI --max-time 20 "$url" | awk 'tolower($1)=="content-length:" {gsub(/\r/,"",$2); print $2; exit}')
  echo "== $f size=$SIZE" >> "$LOG"
  [ -z "${SIZE:-}" ] && SIZE=$(curl -sI --max-time 20 "$url" | awk 'tolower($1)=="content-length:" {gsub(/\r/,"",$2); print $2; exit}')
  [ -z "${SIZE:-}" ] && { echo "NO-SIZE $f" >> "$LOG"; return 1; }
  if [ "$SIZE" -lt 3000000 ]; then
    curl -s --max-time 120 -o "$f" "$url"
  else
    D=".p_$f"; rm -rf "$D"; mkdir -p "$D"
    CH=1048576; n=$(( (SIZE + CH - 1) / CH ))
    for i in $(seq 0 $((n-1))); do
      s=$((i*CH)); e=$((s+CH-1)); [ $e -ge $SIZE ] && e=$((SIZE-1))
      echo "$i $s $e" 
    done > /tmp/ch.$$ 
    cat /tmp/ch.$$ | xargs -P 8 -n 3 bash -c '
      i=$1; s=$2; e=$3; want=$((e-s+1)); out="'"$D"'/p.$i"
      for t in 1 2 3 4; do curl -s --max-time 60 -r $s-$e -o "$out" "'"$url"'"; [ "$(stat -c%s "$out" 2>/dev/null)" = "$want" ] && exit 0; done' _
    cat "$D"/p.* > "$f"; rm -rf "$D"
  fi
  got=$(stat -c%s "$f")
  echo "got=$got want=$SIZE" >> "$LOG"
  if [ "$got" = "$SIZE" ]; then echo "SIZE-OK $f" >> "$LOG"; return 0; else echo "SIZE-BAD $f" >> "$LOG"; return 1; fi
}

par_get e2fsprogs-1.47.1.tar.gz "https://mirrors.edge.kernel.org/pub/linux/kernel/people/tytso/e2fsprogs/v1.47.1/e2fsprogs-1.47.1.tar.gz"
par_get groff-1.23.0.tar.gz "https://ftp.gnu.org/gnu/groff/groff-1.23.0.tar.gz"

rm -f linux-6.10.5.tar.xz; echo "removed linux-6.10.5.tar.xz (使用 6.8.12)" >> "$LOG"

# 重新 tar 校验这两个 + 检查补丁
for f in e2fsprogs-1.47.1.tar.gz groff-1.23.0.tar.gz; do
  tar -tf "$f" >/dev/null 2>&1 && echo "TAR-OK $f" >> "$LOG" || echo "TAR-BAD $f" >> "$LOG"
done
for p in *.patch; do
  lines=$(wc -l < "$p"); hunks=$(grep -c '^@@' "$p" || true)
  echo "PATCH $p lines=$lines hunks=$hunks" >> "$LOG"
done
cat "$LOG"