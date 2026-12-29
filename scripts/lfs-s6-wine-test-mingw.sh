#!/bin/bash
# 测试 mingw-w64 交叉工具链在 LFS chroot 内可用
M=/sources/s6/mingw/root
export LD_LIBRARY_PATH=$M/usr/lib/x86_64-linux-gnu
ls $M/usr/bin | grep -E '^(x86_64|i686)-w64-mingw32-gcc' | head
for t in x86_64-w64-mingw32-gcc-posix i686-w64-mingw32-gcc-posix; do
  echo "== $t =="
  $M/usr/bin/$t --version 2>&1 | head -2
done
echo 'int main(){return 0;}' > /tmp/t.c
$M/usr/bin/x86_64-w64-mingw32-gcc-posix /tmp/t.c -o /tmp/t64.exe && file /tmp/t64.exe 2>/dev/null || ls -l /tmp/t64.exe
$M/usr/bin/i686-w64-mingw32-gcc-posix /tmp/t.c -o /tmp/t32.exe && ls -l /tmp/t32.exe
rm -f /tmp/t.c /tmp/t64.exe /tmp/t32.exe
