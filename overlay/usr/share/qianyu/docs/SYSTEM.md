# qianyu 1.1 LTS 系统介绍

> 出品：蒙阴乾羽网络科技有限公司 · 联系邮箱：qy@qycn.cc · 官方网站：https://qy69.cn

## 一、系统概览

qianyu 是基于 **Ubuntu 24.04 LTS（Noble Numbat）** 与 **Linux 内核** 构建的桌面操作系统，采用 **KDE Plasma** 桌面并深度定制为 **Windows 11 风格布局的现代可爱简约界面**（马卡龙粉紫渐变、云朵泡泡壁纸、圆角窗口、底部居中悬浮圆角任务栏、玫瑰粉强调色）。系统保留完整的 Linux 命令行与软件生态，同时兼容多种应用格式：

| 应用格式 | 运行方式 | 说明 |
| --- | --- | --- |
| Linux 原生应用 / 命令 | 系统自带 | 保留 bash、coreutils、apt 等全部 Linux 命令 |
| deb 软件包 | `apt` / `dpkg` / 双击安装 | 继承 Ubuntu 24.04 软件仓库，`sudo apt install xxx` 或 `sudo dpkg -i xxx.deb` |
| Windows 轻量 exe | Wine（预装） | 双击 exe 或 `qianyu exe 程序.exe` 运行 |
| Android APK | Waydroid 容器（预装 + 离线镜像已内置） | 首次开机自动完成初始化（无需联网），之后 `qianyu apk install 应用.apk` 安装 |

## 二、预装组件

- **浏览器**：Mozilla Firefox（官方 deb 版，主页默认 https://qy69.cn，不与 Snap 绑定）。DNS 由 NetworkManager + systemd-resolved 自动配置，并内置 `223.5.5.5`、`119.29.29.29` 兜底解析，开箱即可联网。
- **Windows 兼容层**：Wine 9.x（含 32/64 位支持，支持轻量 exe 程序）
- **安卓运行环境**：Waydroid（容器化安卓，依赖 binder 内核模块，已随系统自动加载）；系统已**内置 LineageOS 20（Android 13）离线镜像**（`/usr/share/waydroid-extra/images/system.img` 与 `vendor.img`，约 2.3 GB），首次开机由 `qianyu-firstboot` 自动初始化，无需用户自行安装或联网下载。
- **中文输入法**：Fcitx5 + Rime 朙月拼音（简体）——全部开源，开箱即用（`Ctrl+空格` 切换中/英文），可一键切换为 Fcitx5 拼音、IBus Rime、IBus 拼音或关闭
- **桌面环境**：KDE Plasma 5.27 + 自定义主题包 `org.qianyu.win11`（qianyu 现代可爱简约）
- **系统工具**：`qianyu` 统一管理命令（自检 / 文档 / 模块 / 环境变量 / 输入法 / exe / apk / 密码策略）
- **现代可爱简约界面**：马卡龙粉紫配色方案 `qianyu.colors`、云朵泡泡壁纸、圆角窗口、悬浮居中任务栏、24 小时极简时钟、粉色 qianyu 专属开机画面（Plymouth / Plasma Splash），界面全部中文
- **中文系统手册**：桌面“qianyu 系统手册”图标用浏览器打开 `manual.html`（图文中文，含系统介绍与使用教程，Agent 可读）；终端可用 `qianyu docs` 阅读 Markdown 原文
- **硬件驱动全内置**：`linux-firmware` 全量固件（Intel/Realtek/MediaTek/Atheros/Broadcom 等 WiFi、蓝牙、显卡、声卡固件）、笔记本音频 DSP 固件、Intel/AMD CPU 微码、触控板/触摸屏/数位板（libinput + libwacom）、USB 移动存储（exFAT/NTFS）、指纹识别、DKMS 第三方驱动编译环境；WiFi（NetworkManager）与蓝牙（BlueZ/Bluedevil）开箱即用
- **打印与扫描**：CUPS 打印服务 + `printer-driver-all` 全套开源打印驱动（惠普 HPLIP、Gutenprint、PostScript、通用 PCL）+ KDE 打印管理 + SANE 扫描（支持 USB 与网络 IPP/AirPrint 打印机、扫描仪）

## 三、密码策略（用户自主选择）

系统**不强制**开机或日常操作输入密码：

- 默认 `open` 模式：桌面自动登录、`sudo` 免密、关机/重启/挂载/网络等特权操作免密（通过 sudoers 与 polkit 规则实现）。
- 用户可以随时切回系统默认的密码验证：`sudo qianyu password-policy strict`
- 也可以随时重新开启免密模式：`sudo qianyu password-policy open`
- 安装系统时设置的登录密码仍然有效，只是日常不再强制要求输入；用户也可以自行在“系统设置 → 用户”中修改或留空密码策略。

## 四、环境变量

- 用户级：`qianyu env set KEY VALUE`（写入 `~/.config/environment.d/qianyu.conf`）
- 系统级：`sudo qianyu env set --system KEY VALUE`（写入 `/etc/environment.d/90-qianyu.conf`）
- 查看：`qianyu env list`；删除：`qianyu env unset KEY`
- 登录桌面（systemd environment.d）与终端（/etc/profile.d/qianyu.sh）均会自动生效。

## 五、模块化设计

每个功能是一个独立模块，位于 `/etc/qianyu/modules/`，统一由 `qianyu module` 管理，详见 `MODULES.md`：

| 模块 | 功能 |
| --- | --- |
| 00-branding.sh | 品牌与发行版标识 |
| 10-password-policy.sh | 密码策略（open / strict） |
| 20-input-method.sh | 开源中文输入法 |
| 30-wine-exe.sh | Windows exe 运行环境 |
| 40-waydroid-apk.sh | 安卓 APK 运行环境（内置离线镜像） |
| 50-desktop-theme.sh | 现代可爱简约桌面主题 |
| 60-envvars.sh | 环境变量支持 |
| 70-docs.sh | 系统文档与 Agent 入口 |
| 80-drivers.sh | 硬件驱动与固件（WiFi/蓝牙/USB/触控板/显卡/声卡） |
| 85-printing.sh | 打印机与扫描仪（CUPS + 全套驱动） |

模块相互独立，修改或禁用某个模块不影响其他功能；后期维护只需改对应模块文件。

## 六、公司与版权信息

- 公司名称：**蒙阴乾羽网络科技有限公司**
- 联系邮箱：**qy@qycn.cc**
- 官方网站：**https://qy69.cn**
- 系统标识：`/etc/os-release`、`/etc/lsb-release`、`/etc/issue`、`/etc/motd`、桌面“关于此系统”均展示以上信息；开机菜单、安装器、登录界面与壁纸均带有 qianyu 品牌。

## 七、系统信息一览

| 项目 | 值 |
| --- | --- |
| 系统名称 | qianyu 1.1 LTS |
| 基础发行版 | Ubuntu 24.04 LTS (noble) |
| 内核 | Linux 6.x/7.x（Ubuntu HWE 内核） |
| 桌面 | KDE Plasma 5.27（现代可爱简约定制，界面全面中文） |
| 默认会话 | Plasma（X11，稳定兼容；Waydroid 通过内置嵌套 Wayland 窗口运行） |
| 默认输入法 | Fcitx5 + Rime 朙月拼音（简体） |
| 默认用户 | 安装时创建 / Live 会话为 ubuntu |
| 镜像类型 | 完整安装型 Live ISO（可安装到硬盘或直接体验） |

## 八、相关文档

- 中文图文手册（网页）：`/usr/share/qianyu/docs/manual.html`（桌面“qianyu 系统手册”图标）
- 系统介绍：`/usr/share/qianyu/docs/SYSTEM.md`
- 使用教程：`/usr/share/qianyu/docs/TUTORIAL.md`
- 模块说明：`/usr/share/qianyu/docs/MODULES.md`
- Agent 读取指南：`/usr/share/qianyu/docs/AGENT-GUIDE.md`
- Agent 入口：`/etc/qianyu/AGENTS.md`
- 机器可读清单：`/etc/qianyu/manifest.json`

## 1.1 补充说明（R3）
- 用户主目录采用中文命名：桌面 / 下载 / 文档 / 音乐 / 图片 / 视频 / 模板 / 公共。
- 已禁用 Discover 更新通知（避免英文 “Upgrade” 弹窗与后台联网检查），Discover 应用本身仍可手动打开。
- Firefox 默认首选项位于 `/usr/lib/firefox/defaults/pref/qianyu-prefs.js`，可跳过首次运行条款弹窗并关闭遥测。

## 1.1 界面主题（R4 · 现代可爱简约）
- 桌面四个图标（回收站/文件管理器/终端/Firefox 浏览器）使用马卡龙圆角方块自定义图标，桌面目录为 `~/桌面`。
- 全局配色 `qianyu`（马卡龙粉紫）同时写入 `/etc/xdg/kdeglobals` 与用户目录，窗口标题栏、菜单、选中高亮统一为粉色系。
- 终端 Konsole 默认使用 `qianyu` 粉紫奶油配色与 11 号等宽中文字体（`~/.local/share/konsole/`）。
- Firefox 默认使用企业策略强制安装的 `qianyu 现代可爱简约` 主题（`/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi`）。

## 1.1 补充说明（R5）
- Firefox 启动时打开「新标签页 · 搜索主页」（about:newtab），并自动恢复上次未关闭的窗口与标签（browser.startup.page=3）。
- 已禁用 distro-release-notifier（原会弹出英文 “Upgrade” 更新提示并访问外部版本检查服务）。
