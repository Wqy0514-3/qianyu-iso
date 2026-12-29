#!/bin/bash
SRC=/root/qianyu-lfs/sources/s6/wine/wine-9.0
grep -rn 'GraphicsDriver' "$SRC" 2>/dev/null | head -20
echo ---
grep -rn 'wayland' "$SRC/dlls/winex11.drv" --include='*.c' 2>/dev/null | head -10
echo ---
grep -rn 'drivers' "$SRC/dlls/winex11.drv/x11drv_main.c" | head -10