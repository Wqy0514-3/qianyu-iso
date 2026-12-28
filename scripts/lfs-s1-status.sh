#!/bin/bash
echo "== s1-toolchain.log:"
cat /root/qianyu-lfs/logs/s1-toolchain.log 2>/dev/null | tail -15
echo "== step logs:"
for f in /root/qianyu-lfs/logs/s1-*.log; do
  [ -f "$f" ] || continue
  echo "-- $(basename "$f") ($(stat -c%s "$f") bytes)"; tail -3 "$f"
done
echo "== done markers:"; ls /root/qianyu-lfs/lfs/.stage1/ 2>/dev/null
echo "== tools:"; ls /root/qianyu-lfs/lfs/tools/bin 2>/dev/null | head
echo "== running gcc/cc1/make:"; ps aux | grep -E 'cc1|make|configure' | grep -v grep | wc -l