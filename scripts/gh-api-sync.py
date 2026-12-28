#!/usr/bin/env python3
# 通过 GitHub REST API 把本地仓库 HEAD 的完整目录树同步到 GitHub main（绕过不稳定的 git https）
# 用法: python3 gh-api-sync.py <repo_dir> <token_file>
import json, sys, os, time, base64, urllib.request

repo, token_file = sys.argv[1], sys.argv[2]
tok = open(token_file).read().strip()
OWNER, NAME = 'Wqy0514-3', 'qianyu-iso'
API = f'https://api.github.com/repos/{OWNER}/{NAME}'

def call(method, url, data=None, tries=6):
    last = None
    for i in range(tries):
        try:
            req = urllib.request.Request(url, method=method,
                data=json.dumps(data).encode() if data is not None else None,
                headers={'Authorization': f'Bearer {tok}', 'User-Agent': 'qianyu-sync',
                         'Accept': 'application/vnd.github+json',
                         'Content-Type': 'application/json'})
            with urllib.request.urlopen(req, timeout=40) as r:
                return json.loads(r.read().decode())
        except Exception as e:
            last = e; time.sleep(3)
    raise RuntimeError(f'{method} {url} failed: {last}')

# 本地 HEAD 与远端 main
ref = call('GET', f'{API}/git/ref/heads/main')
parent = ref['object']['sha']
base_tree = call('GET', f'{API}/git/commits/{parent}')['tree']['sha']
remote = call('GET', f'{API}/git/trees/{base_tree}?recursive=1')
remote_map = {e['path']: e['sha'] for e in remote.get('tree', []) if e['type'] == 'blob'}
print('remote parent', parent[:10], 'base_tree', base_tree[:10], 'files', len(remote_map))

import subprocess
def git(*a):
    return subprocess.check_output(['git', '-C', repo] + list(a)).decode()
head_tree = git('rev-parse', 'HEAD^{tree}').strip()
head_commit_msg = git('log', '-1', '--format=%s').strip() or 'sync from local'
entries = []
changed = 0
for line in git('ls-tree', '-r', 'HEAD').splitlines():
    meta, path = line.split('\t', 1)
    mode, typ, sha = meta.split()
    if typ != 'blob':
        continue
    if remote_map.get(path) == sha:
        entries.append({'path': path, 'mode': mode, 'type': 'blob', 'sha': sha})
        continue
    content = subprocess.check_output(['git', '-C', repo, 'cat-file', 'blob', sha])
    b64 = base64.b64encode(content).decode()
    res = call('POST', f'{API}/git/blobs', {'content': b64, 'encoding': 'base64'})
    entries.append({'path': path, 'mode': mode, 'type': 'blob', 'sha': res['sha']})
    changed += 1
print('changed/new blobs uploaded:', changed, 'total entries:', len(entries))

new_tree = call('POST', f'{API}/git/trees', {'base_tree': base_tree, 'tree': entries})
msg = (head_commit_msg + '\n\n合并 GitHub 远程 R16 历史与 Gitee 主分支，内容以本提交目录树为准（GitHub API 同步）')
new_commit = call('POST', f'{API}/git/commits', {'message': msg, 'tree': new_tree['sha'], 'parents': [parent]})
upd = call('PATCH', f'{API}/git/refs/heads/main', {'sha': new_commit['sha'], 'force': False})
print('GITHUB-API-SYNC-OK new_commit=%s tree=%s' % (new_commit['sha'], new_tree['sha']))