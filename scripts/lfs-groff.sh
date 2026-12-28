#!/bin/bash
cd /root/qianyu-lfs/sources || exit 1
F=groff-1.23.0.tar.gz
rm -f "$F"
for u in \
 "https://ftp.gnu.org/gnu/groff/$F" \
 "https://mirrors.kernel.org/gnu/groff/$F" \
 "https://mirrors.aliyun.com/gnu/groff/$F" \
 "https://mirror.sjtu.edu.cn/gnu/groff/$F" \
 "https://mirrors.tuna.tsinghua.edu.cn/gnu/groff/$F" ; do
  echo "== try $u"
  curl -sL --retry 2 --max-time 120 -o "$F" "$u"
  sz=$(stat -c%s "$F" 2>/dev/null || echo 0)
  echo "size=$sz"
  if [ "$sz" -gt 1000000 ] && tar -tf "$F" >/dev/null 2>&1; then echo "GROFF-OK $sz"; ls -l "$F"; exit 0; fi
  rm -f "$F"
done
echo "GROFF-FAIL"; exit 1