#!/bin/bash
# qianyu 1.1 R5：Firefox 启动=搜索新标签页 + 恢复上次会话；禁用 distro-release-notifier 弹窗
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

# 1) Firefox 默认首选项
cat > "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js" <<'EOF'
// qianyu 系统 Firefox 默认首选项（首次运行不弹条款窗口，不向外部发送数据）
pref("intl.locale.requested", "zh-CN");
pref("browser.aboutwelcome.enabled", false);
pref("browser.preonboarding.enabled", false);
pref("termsofuse.require-modal", false);
pref("termsofuse.require-notice", false);
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("datareporting.healthreport.uploadEnabled", false);
pref("toolkit.telemetry.enabled", false);
pref("app.shield.optoutstudies.enabled", false);
pref("browser.tabs.crashReporting.sendReport", false);
pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
pref("browser.newtabpage.activity-stream.telemetry", false);
pref("extensions.pocket.enabled", false);
pref("identity.fxaccounts.enabled", false);
pref("browser.shell.checkDefaultBrowser", false);
// 启动打开「新标签页（搜索主页）」，并恢复上次未关闭的窗口/标签
pref("browser.startup.page", 3);
pref("browser.startup.homepage", "about:newtab");
pref("browser.newtabpage.enabled", true);
pref("browser.startup.homepage_override.mstone", "ignore");
pref("startup.homepage_welcome_url", "");
pref("browser.safebrowsing.malware.enabled", false);
pref("browser.safebrowsing.phishing.enabled", false);
pref("browser.safebrowsing.downloads.remote.enabled", false);
EOF
chmod 644 "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js"

cat > "$R/tmp/r5_policy.py" <<'PYEOF'
import json, pathlib
pol = pathlib.Path('/etc/firefox/policies/policies.json')
d = json.loads(pol.read_text(encoding='utf-8'))
p = d['policies']
p['Homepage'] = {'URL': 'about:newtab', 'StartPage': 'homepage'}
p['RestorePreviousSession'] = True
p['NewTabPage'] = True
p['DisplayHomepage'] = True
p['ShowHomeButton'] = True
prefs = p.get('Preferences', {})
prefs['browser.startup.page'] = {'Value': 3, 'Status': 'default'}
prefs['browser.startup.homepage'] = {'Value': 'about:newtab', 'Status': 'default'}
prefs['browser.newtabpage.enabled'] = {'Value': True, 'Status': 'default'}
p['Preferences'] = prefs
txt = json.dumps(d, ensure_ascii=False, indent=2) + '\n'
pol.write_text(txt, encoding='utf-8')
pathlib.Path('/usr/lib/firefox/distribution/policies.json').write_text(txt, encoding='utf-8')
print('POLICY_OK')
PYEOF
chroot "$R" python3 /tmp/r5_policy.py
rm -f "$R/tmp/r5_policy.py"

# 2) 禁用 distro-release-notifier（“有可用更新 / Upgrade” 英文弹窗，且会联网检查新版本）
SO="$R/usr/lib/x86_64-linux-gnu/qt5/plugins/kf5/kded/distroreleasenotifier.so"
if [ -f "$SO" ]; then mv -f "$SO" "$SO.disabled"; fi
mkdir -p "$R/etc/xdg" "$R/etc/skel/.config"
cat > "$R/etc/xdg/kded5rc" <<'EOF'
[Module-distroreleasenotifier]
autoload=false
EOF
cp -f "$R/etc/xdg/kded5rc" "$R/etc/skel/.config/kded5rc"
# 若禁用文件不存在（路径不同）则按文件名查找
find "$R/usr/lib" -name 'distroreleasenotifier.so' -exec mv {} {}.disabled \;

# 3) 同步 overlay
mkdir -p "$OV/usr/lib/firefox/defaults/pref" "$OV/usr/lib/firefox/distribution" "$OV/etc/firefox/policies" "$OV/etc/xdg" "$OV/etc/skel/.config"
cp -f "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js" "$OV/usr/lib/firefox/defaults/pref/qianyu-prefs.js"
cp -f "$R/lib/dummy" /dev/null 2>/dev/null || true
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"
cp -f "$R/etc/xdg/kded5rc" "$OV/etc/xdg/kded5rc"
cp -f "$R/etc/skel/.config/kded5rc" "$OV/etc/skel/.config/kded5rc"

# 4) 文档补充
cat > "$R/tmp/r5_docs.py" <<'PYEOF'
import pathlib
note = "\n## 1.1 补充说明（R5）\n- Firefox 启动时打开「新标签页 · 搜索主页」（about:newtab），并自动恢复上次未关闭的窗口与标签（browser.startup.page=3）。\n- 已禁用 distro-release-notifier（原会弹出英文 “Upgrade” 更新提示并访问外部版本检查服务）。\n"
for name in ('SYSTEM.md', 'AGENT-GUIDE.md'):
    p = pathlib.Path('/usr/share/qianyu/docs') / name
    if p.exists():
        t = p.read_text(encoding='utf-8')
        if '补充说明（R5）' not in t:
            p.write_text(t.rstrip() + '\n' + note, encoding='utf-8')
PYEOF
chroot "$R" python3 /tmp/r5_docs.py
rm -f "$R/tmp/r5_docs.py"
cp -f "$R/usr/share/qianyu/docs/SYSTEM.md" "$R/usr/share/qianyu/docs/AGENT-GUIDE.md" "$OV/usr/share/qianyu/docs/"
echo R5_OK