#!/usr/bin/env python3
# 解析 Debian bookworm wine 32/64 位 + xwayland 运行库依赖闭包
import gzip, re, sys, os

def load(path, arch):
    pkgs = {}
    cur = {}
    with gzip.open(path, 'rt', errors='replace') as f:
        for line in f:
            line = line.rstrip('\n')
            if line == '':
                if cur.get('Package'):
                    cur['_arch'] = cur.get('Architecture', arch)
                    pkgs.setdefault(cur['Package'], []).append(cur)
                cur = {}
                continue
            if line.startswith(' ') and cur:
                continue
            if ':' in line:
                k, v = line.split(':', 1)
                cur[k] = v.strip()
    return pkgs

amd = load('/root/qianyu-lfs/sources/s6/wine/amd64.gz', 'amd64')
i386 = load('/root/qianyu-lfs/sources/s6/wine/i386.gz', 'i386')
# 合并 all 包：在 amd64 索引中出现（all 包在两边都有）
def index_for(arch):
    idx = dict(amd)
    if arch == 'i386':
        for k, v in i386.items():
            idx[k] = v
    return idx

# 已在 LFS 中具备且版本足够新的 amd64 包：跳过（不覆盖主机根）
SKIP_AMD64 = set('''libc6 libc-bin libgcc-s1 libstdc++6 libglib2.0-0 libx11-6 libxext6 libxrender1 libxfixes3 libxi6 libxrandr2 libxcursor1 libxcomposite1 libxdamage1 libxinerama1 libxtst6 libdrm2 libgbm1 libegl1 libegl-mesa0 libepoxy0 libfreetype6 libfontconfig1 libasound2 alsa-ucm-conf libpixman-1-0 libpng16-16 libxml2 libzstd1 liblzma5 libbz2-1.0 libgmp10 libffi8 libpcre2-8-0 libmount1 libblkid1 libcap2 libudev1 libz1 zlib1g libdbus-1-3 libexpat1 libxkbcommon0 libxcb1 libxau6 libxdmcp6 libbsd0 libmd0 libselinux1 libuuid1 libfribidi0 libthai0 libdatrie1 libgraphite2-3 libharfbuzz0b libglib2.0-data zlib1g-dev'''.split())

def deps_of(p):
    d = p.get('Depends', '')
    out = []
    for clause in d.split(','):
        clause = clause.strip()
        if not clause:
            continue
        alts = [a.strip() for a in clause.split('|')]
        out.append(alts)
    return out

def first_name(alt):
    m = re.match(r'^([a-zA-Z0-9.+_-]+)', alt)
    return m.group(1) if m else None

def resolve(seeds):
    chosen = {}
    queue = []  # (name, arch)
    for s in seeds:
        queue.append(s)
    missing = []
    while queue:
        name, arch = queue.pop(0)
        key = (name, arch)
        if key in chosen:
            continue
        idx = amd if arch == 'amd64' else index_for('i386')
        cands = idx.get(name)
        if not cands:
            missing.append(key)
            continue
        # 选择第一条
        p = cands[0]
        real_arch = p.get('_arch', arch)
        if arch == 'amd64' and name in SKIP_AMD64:
            chosen[key] = {'skip': True, 'arch': real_arch}
            continue
        chosen[key] = {'pkg': p, 'arch': real_arch}
        for alts in deps_of(p):
            picked = None
            for a in alts:
                n = first_name(a)
                if not n:
                    continue
                # 先同架构，再 all/amd64
                if (n, arch) in chosen:
                    picked = None
                    break
                if arch == 'amd64':
                    if n in idx:
                        picked = (n, 'amd64')
                        break
                else:
                    if n in idx:
                        picked = (n, 'i386')
                        break
                    if n in amd and (amd[n][0].get('Architecture') == 'all'):
                        picked = (n, 'amd64')
                        break
            if picked:
                queue.append(picked)
    return chosen, missing

all_arch = [('wine64', 'amd64'), ('wine32', 'i386'), ('wine', 'amd64'), ('libwine', 'amd64'), ('libwine', 'i386'), ('xwayland', 'amd64')]
chosen, missing = resolve(all_arch)
print('缺包：', missing)
from collections import Counter
archs = Counter(v.get('arch') for v in chosen.values() if 'pkg' in v)
print('解析到包数量：', sum(1 for v in chosen.values() if 'pkg' in v), dict(archs), '跳过(主机已有)：', sum(1 for v in chosen.values() if v.get('skip')))
if '-v' in sys.argv:
    for k, v in sorted(chosen.items()):
        if 'pkg' in v:
            print(k[1], v['arch'], k[0], v['pkg'].get('Version'))
if '-u' in sys.argv:
    for (nm, a) in sorted(chosen.keys()):
        v = chosen[(nm, a)]
        if 'pkg' in v:
            print(a, v['arch'], nm, v['pkg'].get('Version'), v['pkg'].get('Installed-Size'))