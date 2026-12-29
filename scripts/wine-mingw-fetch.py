#!/usr/bin/env python3
# 下载并解包 bookworm mingw-w64 交叉工具链到 /root/qianyu-lfs/sources/s6/mingw/root（不进 LFS 镜像）
import gzip, os, subprocess, sys

BASE = '/root/qianyu-lfs/sources/s6/wine/amd64.gz'
OUT = '/root/qianyu-lfs/sources/s6/mingw'
DEBS = OUT + '/debs'
ROOT = OUT + '/root'
MIRROR = 'https://mirrors.tuna.tsinghua.edu.cn/debian/'

want = [
    'gcc-mingw-w64-x86-64-posix', 'gcc-mingw-w64-i686-posix',
    'g++-mingw-w64-x86-64-posix', 'g++-mingw-w64-i686-posix',
    'gcc-mingw-w64-x86-64-posix-runtime', 'gcc-mingw-w64-i686-posix-runtime',
    'gcc-mingw-w64-base',
    'binutils-mingw-w64-x86-64', 'binutils-mingw-w64-i686', 'binutils-common',
    'mingw-w64-x86-64-dev', 'mingw-w64-i686-dev', 'mingw-w64-common',
    'libisl23', 'libmpc3', 'libmpfr6',
]

pkgs = {}
cur = {}
with gzip.open(BASE, 'rt', errors='replace') as f:
    for line in f:
        line = line.rstrip('\n')
        if line == '':
            if cur.get('Package'):
                pkgs.setdefault(cur['Package'], cur)
            cur = {}
            continue
        if line.startswith(' '):
            continue
        if ':' in line:
            k, v = line.split(':', 1)
            cur[k] = v.strip()

os.makedirs(DEBS, exist_ok=True)
os.makedirs(ROOT, exist_ok=True)
for name in want:
    p = pkgs.get(name)
    if not p:
        print('缺失包信息:', name)
        sys.exit(1)
    fn = p['Filename']
    dest = os.path.join(DEBS, os.path.basename(fn))
    if not os.path.exists(dest):
        url = MIRROR + fn
        print('下载', name, '->', os.path.basename(fn), flush=True)
        subprocess.run(['curl', '-fsSL', '--retry', '3', '-o', dest, url], check=True)
    subprocess.run(['dpkg-deb', '-x', dest, ROOT], check=True)
    print('解包', name, '完成', flush=True)
print('MINGW-EXTRACT-OK')