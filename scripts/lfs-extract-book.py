#!/usr/bin/env python3
# 从 LFS 12.2 systemd 书 HTML 中提取各小节的 <pre> 命令块，输出精简文本供核对
import re, html, sys

src = sys.argv[1]
dst = sys.argv[2]
s = open(src, encoding='utf-8', errors='replace').read()

# 找所有 h1..h4 标题位置
heads = []
for m in re.finditer(r'<h([1-4])[^>]*>(.*?)</h\1>', s, flags=re.S):
    title = html.unescape(re.sub(r'<[^>]+>', '', m.group(2))).strip()
    title = re.sub(r'\s+', ' ', title)
    heads.append((m.start(), m.end(), len(m.group(1)), title))

out = []
for i, (st, en, lvl, title) in enumerate(heads):
    nxt = heads[i+1][0] if i+1 < len(heads) else len(s)
    if lvl > 3:
        continue
    body = s[en:nxt]
    pres = re.findall(r'<pre[^>]*>(.*?)</pre>', body, flags=re.S)
    if not pres:
        continue
    out.append('\n' + '#' * min(lvl, 3) + ' ' + title)
    for p in pres:
        t = re.sub(r'<[^>]+>', '', p)
        t = html.unescape(t)
        out.append(t.strip('\n'))
        out.append('  ...')
open(dst, 'w', encoding='utf-8').write('\n'.join(out))
print('sections:', len(out), 'chars:', sum(len(x) for x in out))