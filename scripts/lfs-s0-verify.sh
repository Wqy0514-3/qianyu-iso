#!/bin/bash
# 校验全部 LFS 12.2 源码包 + 6.8.12 内核完整性（补丁按补丁文件校验）
cd /root/qianyu-lfs/sources || exit 1
OUT=/root/qianyu-lfs/logs/s0-verify.log
: > "$OUT"
bad=0; ok=0; miss=0; pok=0
while IFS= read -r url; do
  [ -z "$url" ] && continue
  b="${url##*/}"
  if [ ! -s "$b" ]; then echo "MISS $b" >> "$OUT"; miss=$((miss+1)); continue; fi
  case "$b" in
    *.patch)
      if grep -q '^@@' "$b"; then pok=$((pok+1)); else echo "BAD-PATCH $b" >> "$OUT"; bad=$((bad+1)); fi ;;
    *)
      if tar -tf "$b" >/dev/null 2>&1; then ok=$((ok+1)); else echo "BAD  $b ($(stat -c%s "$b"))" >> "$OUT"; bad=$((bad+1)); fi ;;
  esac
done < wget-list
if tar -tJf linux-6.8.12.tar.xz >/dev/null 2>&1; then echo "KERNEL-OK linux-6.8.12.tar.xz $(stat -c%s linux-6.8.12.tar.xz)" >> "$OUT"; else echo "KERNEL-BAD" >> "$OUT"; fi
echo "SUMMARY tarballs_ok=$ok patches_ok=$pok bad=$bad miss=$miss size=$(du -sh . | cut -f1)" >> "$OUT"
cat "$OUT"