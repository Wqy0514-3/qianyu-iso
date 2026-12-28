#!/bin/bash
# 将本地仓库 main 推送到 GitHub（重试 6 次）
R=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/opensource/qianyu
for i in 1 2 3 4 5 6; do
  echo "== try $i $(date +%T)"
  if timeout 60 git -C "$R" push origin main:main 2>&1; then echo "GITHUB-PUSH-OK try=$i"; exit 0; fi
  sleep 6
done
echo "GITHUB-PUSH-FAILED"