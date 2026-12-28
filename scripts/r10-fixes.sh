#!/bin/bash
# qianyu 1.1 R10：修复首选项冲突
# 1) policies Homepage.StartPage=homepage 会把 browser.startup.page 强制为 1，导致“恢复上次会话”失效 → 去掉 StartPage
# 2) 登录自动应用配色：先切 BreezeLight 再切 qianyu（plasma-apply-colorscheme 同名会跳过）
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

cat > "$R/tmp/r10.py" <<'PYEOF'
import json, pathlib
for p in ('/etc/firefox/policies/policies.json', '/usr/lib/firefox/distribution/policies.json'):
    f = pathlib.Path(p)
    d = json.loads(f.read_text(encoding='utf-8'))
    hp = d['policies'].get('Homepage')
    if isinstance(hp, dict):
        hp.pop('StartPage', None)
        hp['URL'] = 'about:newtab'
        hp['Locked'] = False
    f.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('POLICIES_OK')
PYEOF
chroot "$R" python3 /tmp/r10.py; rm -f "$R/tmp/r10.py"

cat > "$R/usr/local/bin/qianyu-apply-theme" <<'EOF'
#!/bin/sh
# 登录后把 Plasma 配色方案设为 qianyu（粉色标题栏/高亮）。
# 注意：plasma-apply-colorscheme 在“配置里已是 qianyu”时会直接返回而不刷新运行中的 KWin，
# 因此先切到 BreezeLight 再切回 qianyu，确保标题栏/面板真正变成粉色。
plasma-apply-colorscheme BreezeLight >/dev/null 2>&1 || true
sleep 1
plasma-apply-colorscheme qianyu >/dev/null 2>&1 || true
EOF
chmod +x "$R/usr/local/bin/qianyu-apply-theme"
cp -f "$R/usr/local/bin/qianyu-apply-theme" "$OV/usr/local/bin/qianyu-apply-theme"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"
echo R10_OK