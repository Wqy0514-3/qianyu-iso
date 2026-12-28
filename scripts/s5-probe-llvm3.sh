#!/bin/bash
M=https://mirrors.tuna.tsinghua.edu.cn/debian
for d in c/cmake l/llvm-toolchain-19; do
  echo "== $d"
  curl -sL -m 30 "$M/pool/main/$d/" | grep -oE 'href="[^"]+"' | sed 's/href="//;s/"$//' | grep -E 'orig\.tar' | sort -uV | tail -6
done