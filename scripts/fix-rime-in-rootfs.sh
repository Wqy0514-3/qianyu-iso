#!/bin/bash
# 在 WSL 的 rootfs 中安装 Rime 拼音/双拼/五笔方案数据（原 ISO 只装了 rime-essay/rime-prelude，缺 schema，导致 fcitx5-rime 首次启动报错）
set -e
R=/root/qianyu-build/rootfs
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null || true; done
chroot $R apt-get update -qq 2>&1 | tail -2
chroot $R env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends rime-data-luna-pinyin rime-data-double-pinyin rime-data-wubi 2>&1 | tail -4
echo "--- schemas:"
find $R/usr/share/rime-data -maxdepth 1 -name '*.schema.yaml' | sort
echo "--- deployer:"
find $R/usr/lib -name 'rime_deployer' 2>/dev/null || true