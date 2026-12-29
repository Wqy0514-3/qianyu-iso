#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
# 在 chroot 内用 mingw-w64 交叉编译测试用 Windows 程序（仅验证，不入镜像）
M=/sources/s6/mingw/root
export LD_LIBRARY_PATH=$M/usr/lib/x86_64-linux-gnu
OUT=/sources/s6/wine/test
mkdir -p "$OUT"
G=$M/usr/bin
# 32 位（带窗口）
$G/i686-w64-mingw32-gcc-posix -O2 -s -mwindows /sources/s6/wine/test.c -o "$OUT/qianyu-test32.exe" -lgdi32 -luser32 && echo "32 位 OK $(ls -l "$OUT/qianyu-test32.exe" | awk '{print $5}')"
# 64 位（带窗口）
$G/x86_64-w64-mingw32-gcc-posix -O2 -s -mwindows /sources/s6/wine/test.c -o "$OUT/qianyu-test64.exe" -lgdi32 -luser32 && echo "64 位 OK $(ls -l "$OUT/qianyu-test64.exe" | awk '{print $5}')"
# 32 位控制台程序（用于命令行冒烟测试）
printf '#include <stdio.h>\nint main(void){printf("QIANYU-WINE-SMOKE-32\\n");return 0;}\n' > /tmp/smoke.c
$G/i686-w64-mingw32-gcc-posix -O2 -s /tmp/smoke.c -o "$OUT/smoke32.exe" && echo "smoke32 OK"
cp "$OUT/qianyu-test32.exe" /sources/s6/wine/test/示例工具.exe 2>/dev/null || true
ls -l "$OUT"