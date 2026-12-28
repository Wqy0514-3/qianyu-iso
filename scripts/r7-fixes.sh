#!/bin/bash
# qianyu 1.1 R7：修复 Firefox 窗口按钮（关闭/最大化/最小化）不可见
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
F=$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js

# 1) 使用系统标题栏（KWin 粉色装饰绘制窗口按钮，始终清晰可见）+ 主题配色明确为浅色
grep -q 'browser.tabs.inTitlebar' "$F" || cat >> "$F" <<'EOF'
// 使用系统标题栏，窗口的关闭/最大化/最小化按钮由 KWin 绘制（清晰可见）
pref("browser.tabs.inTitlebar", 0);
EOF

cat > "$R/tmp/r7_fix.py" <<'PYEOF'
import json, pathlib, zipfile, tempfile, shutil
# 主题：强制 light 配色，避免自动推断出白色图标
xpi = pathlib.Path('/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi')
zin = zipfile.ZipFile(xpi)
man = json.loads(zin.read('manifest.json').decode('utf-8'))
zin.close()
man['theme']['properties'] = {'color_scheme': 'light', 'content_color_scheme': 'light'}
tmp = xpi.with_suffix('.tmp')
with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('manifest.json', json.dumps(man, ensure_ascii=False, indent=2))
tmp.replace(xpi)
print('XPI_REBUILT', xpi.stat().st_size)

pol = pathlib.Path('/etc/firefox/policies/policies.json')
d = json.loads(pol.read_text(encoding='utf-8'))
prefs = d['policies'].setdefault('Preferences', {})
prefs['browser.tabs.inTitlebar'] = {'Value': 0, 'Status': 'default'}
txt = json.dumps(d, ensure_ascii=False, indent=2) + '\n'
pol.write_text(txt, encoding='utf-8')
pathlib.Path('/usr/lib/firefox/distribution/policies.json').write_text(txt, encoding='utf-8')
print('POLICY_OK')
PYEOF
chroot "$R" python3 /tmp/r7_fix.py
rm -f "$R/tmp/r7_fix.py"

cp -f "$F" "$OV/usr/lib/firefox/defaults/pref/qianyu-prefs.js"
cp -f "$R/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi" "$OV/usr/lib/firefox/distribution/extensions/"
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"
echo R7_OK