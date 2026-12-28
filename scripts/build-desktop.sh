#!/bin/bash
# 构建 qianyu 自研 Rust 桌面组件（零 crate 依赖，直接链 LFS 的 cairo/pango/glib）
# 用法：bash build-desktop.sh [crate 名...]  不带参数则构建全部
set -eu
ROOT=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy
L=/root/qianyu-lfs/lfs/usr/lib
export RUSTFLAGS="-C link-arg=-Wl,-rpath-link=$L:/root/qianyu-lfs/lfs/lib -C link-arg=$L/libcairo.so -C link-arg=$L/libpango-1.0.so -C link-arg=$L/libpangocairo-1.0.so -C link-arg=$L/libgobject-2.0.so -C link-arg=$L/libglib-2.0.so -C link-arg=$L/libxkbcommon.so"
export CARGO_TARGET_DIR=/root/qianyu-lfs/cargo-target
list=("$@")
if [ ${#list[@]} -eq 0 ]; then
  mapfile -t list < <(ls "$ROOT/desktop")
fi
for name in "${list[@]}"; do
  if [ "$name" = "qianyu-ui" ]; then continue; fi
  echo "== 构建 $name =="
  (cd "$ROOT/desktop/$name" && cargo build --release 2>&1 | grep -E "^(error|warning: unused|warning: unreachable|    Finished)" | head -8 || true)
  out="$CARGO_TARGET_DIR/release/$name"
  if [ -f "$out" ]; then
    cp -f "$out" "$ROOT/system-files/usr/bin/$name"
    chmod 755 "$ROOT/system-files/usr/bin/$name"
    cp -f "$out" "/root/qianyu-lfs/lfs/usr/bin/$name"
    ls -lh "/root/qianyu-lfs/lfs/usr/bin/$name" | awk '{print "  ->", $9, $5}'
  else
    echo "  !! 构建失败: $name"
    exit 1
  fi
done
echo "完成"
