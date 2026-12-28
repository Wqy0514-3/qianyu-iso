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
// 使用系统标题栏，窗口的关闭/最大化/最小化按钮由 KWin 绘制（清晰可见）
pref("browser.tabs.inTitlebar", 0);
