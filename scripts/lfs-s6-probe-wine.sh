#!/bin/bash
L=/root/qianyu-lfs/lfs
echo "== kernel 32bit =="
(grep -E 'CONFIG_IA32_EMULATION|CONFIG_X86_X32|CONFIG_COMPAT=' "$L/boot/config-6.8.12-qianyu" 2>/dev/null || zcat "$L/boot/config-6.8.12-qianyu" 2>/dev/null | grep -E 'IA32_EMULATION|CONFIG_COMPAT=') | head -8
echo "== lfs lib dirs =="
ls "$L/lib" 2>/dev/null | grep -E 'ld-linux|i386|x86_64'
ls "$L/usr/lib" 2>/dev/null | grep -E '^(i386|x86_64)'
echo "== lfs wine tools =="
ls "$L/usr/bin" | grep -iE 'wine|wineserver' || echo none
echo "== wine pkgs in bookworm amd64 =="
cd /tmp
curl -fsSL -o bw-main-amd64.gz https://mirrors.tuna.tsinghua.edu.cn/debian/dists/bookworm/main/binary-amd64/Packages.gz || exit 1
gzip -dc bw-main-amd64.gz | awk '/^Package: (wine|wine64|libwine|wine32|wine64-preloader|libwine-dev)$/{p=1} p&&/^(Package|Version|Filename|Depends|Architecture):/{print} p&&/^$/{print "---"; p=0}' | head -80
echo "== wine pkgs in bookworm i386 =="
curl -fsSL -o bw-main-i386.gz https://mirrors.tuna.tsinghua.edu.cn/debian/dists/bookworm/main/binary-i386/Packages.gz || exit 1
gzip -dc bw-main-i386.gz | awk '/^Package: (wine|wine32|libwine|libwine-dev)$/{p=1} p&&/^(Package|Version|Filename|Depends|Architecture):/{print} p&&/^$/{print "---"; p=0}' | head -60
