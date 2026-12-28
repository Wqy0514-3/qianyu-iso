# qianyu · AGENTS.md（Agent 入口）

本系统为 **qianyu 1.1 LTS**（基于 Ubuntu 24.04 LTS，KDE Plasma 现代可爱简约桌面，Win11 风格布局）。
出品：**蒙阴乾羽网络科技有限公司** · 邮箱：**qy@qycn.cc** · 官网：**https://qy69.cn**

Agent 请按以下顺序读取，不要凭猜测：
1. `cat /etc/qianyu/manifest.json` —— 机器可读系统清单
2. `cat /usr/share/qianyu/docs/SYSTEM.md` —— 系统介绍
3. `cat /usr/share/qianyu/docs/TUTORIAL.md` —— 使用教程
4. `cat /usr/share/qianyu/docs/MODULES.md` —— 模块化结构
5. `cat /usr/share/qianyu/docs/AGENT-GUIDE.md` —— Agent 读取指南与任务速查
6. `qianyu doctor` —— 运行时自检
（人类可读中文图文手册：`/usr/share/qianyu/docs/manual.html`，桌面“qianyu 系统手册”图标）

核心事实：
- 包管理：apt/dpkg（deb）；浏览器：Firefox；exe：Wine（`qianyu exe x.exe`）；apk：Waydroid（安卓镜像已内置 `/usr/share/waydroid-extra/images/{system.img,vendor.img}`，首次开机自动离线初始化；`qianyu apk status` / `qianyu apk install x.apk`）。
- 输入法：Fcitx5 + Rime（开源，默认开箱即用，`Ctrl+空格` 切换；可用 `qianyu im set` 更换）。
- 密码：默认 open 模式不强制密码（sudo/polkit 免密、自动登录），可用 `sudo qianyu password-policy strict|open` 切换。
- 环境变量：`qianyu env set KEY VALUE`（用户级）、`sudo qianyu env set --system KEY VALUE`（系统级）。
- 模块：`/etc/qianyu/modules/*.sh`，每模块独立 apply/status；新增功能请新增模块文件而不是改主程序。
- 界面：现代可爱简约浅色主题（org.qianyu.win11 + qianyu.colors 马卡龙粉紫），布局见主题包 `contents/layouts/org.kde.plasma.desktop-layout.js`，壁纸 `/usr/share/wallpapers/qianyu/`。
- 网络：NetworkManager + systemd-resolved，`/etc/resolv.conf` 为指向 `../run/systemd/resolve/stub-resolv.conf` 的符号链接；`/etc/systemd/resolved.conf.d/10-qianyu-dns.conf` 配置兜底 DNS 223.5.5.5 / 119.29.29.29。
- 驱动：全量固件与 WiFi/蓝牙/USB/触控板驱动已内置（`qianyu module status 80-drivers`）；CUPS 打印与 SANE 扫描已预装（`qianyu module status 85-printing`）。

## 1.1 补充说明（R3）
- 用户主目录采用中文命名：桌面 / 下载 / 文档 / 音乐 / 图片 / 视频 / 模板 / 公共。
- 已禁用 Discover 更新通知（避免英文 “Upgrade” 弹窗与后台联网检查），Discover 应用仍可手动打开。
- Firefox 默认首选项位于 /usr/lib/firefox/defaults/pref/qianyu-prefs.js（跳过首次运行条款弹窗、关闭遥测）。
