#!/bin/bash
# qianyu 1.1 R6：Firefox 首启条款窗彻底绕过（正确 pref 名）；修正策略文件
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

cat > "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js" <<'EOF'
// qianyu 系统 Firefox 默认首选项（不弹首次运行/条款窗口，不向外部发送遥测）
pref("intl.locale.requested", "zh-CN");
pref("browser.aboutwelcome.enabled", false);
pref("browser.preonboarding.enabled", false);
pref("termsofuse.bypassNotification", true);
pref("termsofuse.acceptedVersion", "9999.0");
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);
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

cat > "$R/tmp/r6_policy.py" <<'PYEOF'
import json, pathlib
pol = pathlib.Path('/etc/firefox/policies/policies.json')
d = json.loads(pol.read_text(encoding='utf-8'))
p = d['policies']
p.pop('RestorePreviousSession', None)  # 该键非全部版本支持，改用 pref browser.startup.page=3
p['Homepage'] = {'URL': 'about:newtab', 'StartPage': 'homepage'}
p['NewTabPage'] = True
p['DisplayHomepage'] = True
p['ShowHomeButton'] = True
# 书签：去掉 Folder 字段（仅在 Placement=menu 时允许）
bm = []
for b in p.get('Bookmarks', []):
    bm.append({'Title': b.get('Title', 'qy69.cn'), 'URL': b.get('URL', 'https://qy69.cn'), 'Placement': 'toolbar'})
p['Bookmarks'] = bm
prefs = p.get('Preferences', {})
prefs['browser.startup.page'] = {'Value': 3, 'Status': 'default'}
prefs['browser.startup.homepage'] = {'Value': 'about:newtab', 'Status': 'default'}
prefs['browser.newtabpage.enabled'] = {'Value': True, 'Status': 'default'}
prefs['termsofuse.bypassNotification'] = {'Value': True, 'Status': 'default'}
prefs['termsofuse.acceptedVersion'] = {'Value': '9999.0', 'Status': 'default'}
prefs['datareporting.policy.dataSubmissionPolicyBypassNotification'] = {'Value': True, 'Status': 'default'}
prefs.pop('termsofuse.require-modal', None)
prefs.pop('termsofuse.require-notice', None)
prefs.pop('browser.download.dir', None)
p['Preferences'] = prefs
txt = json.dumps(d, ensure_ascii=False, indent=2) + '\n'
pol.write_text(txt, encoding='utf-8')
pathlib.Path('/usr/lib/firefox/distribution/policies.json').write_text(txt, encoding='utf-8')
print('POLICY_OK')
PYEOF
chroot "$R" python3 /tmp/r6_policy.py
rm -f "$R/tmp/r6_policy.py"
cp -f "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js" "$OV/usr/lib/firefox/defaults/pref/qianyu-prefs.js"
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"
echo R6_OK