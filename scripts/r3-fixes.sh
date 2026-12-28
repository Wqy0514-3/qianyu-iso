#!/bin/bash
# qianyu 1.1 R3 修复：Discover 通知弹窗英文、桌面目录中文名、Firefox 首次运行弹窗
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

# 1) 禁用 Discover 更新通知（避免英文 Upgrade 弹窗与后台联网检查）
D=$R/etc/xdg/autostart/org.kde.discover.notifier.desktop
sed -i '/^Hidden=/d' "$D"
echo 'Hidden=true' >> "$D"
mkdir -p "$R/etc/skel/.config/autostart"
cp -f "$D" "$R/etc/skel/.config/autostart/org.kde.discover.notifier.desktop"
mkdir -p "$OV/etc/xdg/autostart" "$OV/etc/skel/.config/autostart"
cp -f "$D" "$OV/etc/xdg/autostart/org.kde.discover.notifier.desktop"
cp -f "$D" "$OV/etc/skel/.config/autostart/org.kde.discover.notifier.desktop"
# 若系统已有用户目录配置，也一并禁用

# 2) 用户目录全部中文（桌面/下载/文档…）
cat > "$R/etc/xdg/user-dirs.defaults" <<'EOF'
# qianyu 默认用户目录（全部中文）
DESKTOP=桌面
DOWNLOAD=下载
TEMPLATES=模板
PUBLICSHARE=公共
DOCUMENTS=文档
MUSIC=音乐
PICTURES=图片
VIDEOS=视频
EOF
mkdir -p "$R/etc/skel/.config"
cat > "$R/etc/skel/.config/user-dirs.dirs" <<'EOF'
# qianyu 用户目录配置（中文）
XDG_DESKTOP_DIR="$HOME/桌面"
XDG_DOWNLOAD_DIR="$HOME/下载"
XDG_TEMPLATES_DIR="$HOME/模板"
XDG_PUBLICSHARE_DIR="$HOME/公共"
XDG_DOCUMENTS_DIR="$HOME/文档"
XDG_MUSIC_DIR="$HOME/音乐"
XDG_PICTURES_DIR="$HOME/图片"
XDG_VIDEOS_DIR="$HOME/视频"
EOF
cp -f "$R/etc/xdg/user-dirs.defaults" "$OV/etc/xdg/user-dirs.defaults"
mkdir -p "$OV/etc/skel/.config"
cp -f "$R/etc/skel/.config/user-dirs.dirs" "$OV/etc/skel/.config/user-dirs.dirs"

# 3) Firefox：默认首选项（跳过首次运行/条款弹窗、关闭遥测与联网上报）
mkdir -p "$R/usr/lib/firefox/defaults/pref"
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
pref("browser.startup.homepage", "https://qy69.cn");
pref("browser.startup.homepage_override.mstone", "ignore");
pref("startup.homepage_welcome_url", "");
pref("browser.safebrowsing.malware.enabled", false);
pref("browser.safebrowsing.phishing.enabled", false);
pref("browser.safebrowsing.downloads.remote.enabled", false);
EOF
chmod 644 "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js"
# 策略文件同时放置到 distribution 目录（双保险）
mkdir -p "$R/usr/lib/firefox/distribution"
cp -f "$R/etc/firefox/policies/policies.json" "$R/usr/lib/firefox/distribution/policies.json"
# 修正下载目录占位符（{user} 在 Firefox 中不会被替换）
sed -i 's#/home/{user}/下载#/home/qianyu/下载#' "$R/etc/firefox/policies/policies.json" "$R/usr/lib/firefox/distribution/policies.json"
mkdir -p "$OV/usr/lib/firefox/defaults/pref" "$OV/usr/lib/firefox/distribution" "$OV/etc/firefox/policies"
cp -f "$R/usr/lib/firefox/defaults/pref/qianyu-prefs.js" "$OV/usr/lib/firefox/defaults/pref/qianyu-prefs.js"
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"

# 4) 文档补充说明
cat > "$R/tmp/r3_docs.py" <<'PYEOF'
import pathlib
note = "\n## 1.1 补充说明（R3）\n- 用户主目录采用中文命名：桌面 / 下载 / 文档 / 音乐 / 图片 / 视频 / 模板 / 公共。\n- 已禁用 Discover 更新通知（避免英文 “Upgrade” 弹窗与后台联网检查），Discover 应用本身仍可手动打开。\n- Firefox 默认首选项位于 `/usr/lib/firefox/defaults/pref/qianyu-prefs.js`，可跳过首次运行条款弹窗并关闭遥测。\n"
for name in ('SYSTEM.md', 'AGENT-GUIDE.md'):
    p = pathlib.Path('/usr/share/qianyu/docs') / name
    if p.exists():
        t = p.read_text(encoding='utf-8')
        if '1.1 补充说明（R3）' not in t:
            p.write_text(t.rstrip() + '\n' + note, encoding='utf-8')
PYEOF
chroot "$R" python3 /tmp/r3_docs.py
cp -f "$R/usr/share/qianyu/docs/SYSTEM.md" "$OV/usr/share/qianyu/docs/SYSTEM.md"
cp -f "$R/usr/share/qianyu/docs/AGENT-GUIDE.md" "$OV/usr/share/qianyu/docs/AGENT-GUIDE.md"
cp -f "$R/etc/qianyu/AGENTS.md" "$OV/etc/qianyu/AGENTS.md" 2>/dev/null || true
rm -f "$R/tmp/r3_docs.py"
echo R3_FIXES_OK