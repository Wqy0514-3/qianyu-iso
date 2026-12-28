#!/bin/bash
# qianyu 1.1 R9：Firefox 企业级 autoconfig，锁定“启动恢复上次会话 + 新标签页(搜索主页)”，确保不弹恢复提示
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
F=$R/usr/lib/firefox

cat > "$F/defaults/pref/autoconfig.js" <<'EOF'
// qianyu 自动配置入口（先于用户首选项执行）
pref("general.config.filename", "qianyu.cfg");
pref("general.config.obscure_value", 0);
pref("general.config.sandbox_enabled", false);
EOF

cat > "$F/qianyu.cfg" <<'EOF'
// qianyu 系统级 Firefox 策略（第一行必须为注释）
// 启动：恢复上次未关闭的窗口/标签；没有会话时显示新标签页（搜索主页）
lockPref("browser.startup.page", 3);
lockPref("browser.startup.homepage", "about:newtab");
lockPref("browser.newtabpage.enabled", true);
lockPref("browser.startup.homepage_override.mstone", "ignore");
lockPref("startup.homepage_welcome_url", "");
lockPref("browser.shell.checkDefaultBrowser", false);
// 中文界面
defaultPref("intl.locale.requested", "zh-CN");
// 窗口按钮：使用系统标题栏（KWin 绘制，始终可见）
lockPref("browser.tabs.inTitlebar", 0);
// 首次运行/条款弹窗与遥测全部关闭（不向外部服务器发送数据）
defaultPref("browser.aboutwelcome.enabled", false);
defaultPref("browser.preonboarding.enabled", false);
lockPref("termsofuse.bypassNotification", true);
lockPref("termsofuse.acceptedVersion", "9999.0");
defaultPref("datareporting.policy.dataSubmissionEnabled", false);
lockPref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);
lockPref("datareporting.healthreport.uploadEnabled", false);
lockPref("toolkit.telemetry.enabled", false);
lockPref("toolkit.telemetry.unified", false);
lockPref("app.shield.optoutstudies.enabled", false);
lockPref("browser.tabs.crashReporting.sendReport", false);
lockPref("browser.newtabpage.activity-stream.feeds.telemetry", false);
lockPref("browser.newtabpage.activity-stream.telemetry", false);
lockPref("extensions.pocket.enabled", false);
lockPref("identity.fxaccounts.enabled", false);
lockPref("browser.safebrowsing.malware.enabled", false);
lockPref("browser.safebrowsing.phishing.enabled", false);
lockPref("browser.safebrowsing.downloads.remote.enabled", false);
EOF
chmod 644 "$F/qianyu.cfg" "$F/defaults/pref/autoconfig.js"
cp -f "$F/qianyu.cfg" "$OV/usr/lib/firefox/qianyu.cfg"
cp -f "$F/defaults/pref/autoconfig.js" "$OV/usr/lib/firefox/defaults/pref/autoconfig.js"
echo R9_OK