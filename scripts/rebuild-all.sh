#!/bin/bash
# qianyu 镜像完整重建流程（在 WSL2 Debian 中 root 运行）
# 用法: bash rebuild-all.sh all | repack | mkiso
set -e
S=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts
step() { echo "=== $1 $(date '+%T') ==="; }

case "${1:-all}" in
  all)
    step extract;  bash $S/build-in-wsl.sh extract
    step unsquash; bash $S/build-in-wsl.sh unsquash
    step chroot;   bash $S/build-in-wsl.sh chroot
    step overlay;  bash $S/build-in-wsl.sh overlay
    step postfix;  bash $S/postfix-live.sh
    step defaults; bash $S/fix-defaults2.sh
    step grub-zh;  bash $S/fix-grub-zh4.sh
    step round2;   bash $S/fix-round2.sh
    step repack;   bash $S/build-in-wsl.sh repack
    step mkiso;    bash $S/build-in-wsl.sh mkiso
    ;;
  repack|mkiso) bash $S/build-in-wsl.sh "$1" ;;
  *) echo "用法: $0 all|repack|mkiso"; exit 2 ;;
esac
echo "DONE $(date '+%T')"