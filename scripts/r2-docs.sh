set -e
R=/root/qianyu-build/rootfs
D=$R/usr/share/qianyu/docs

cat > $D/SYSTEM.md <<'EOF'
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
- 系统标识：`/etc/os-release`、`/etc/lsb-release`、`/etc/issue`、`/etc/motd`、桌面“关于本机”均展示以上信息；开机菜单、安装器、登录界面与壁纸均带有 qianyu 品牌。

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
EOF

cat > $D/TUTORIAL.md <<'EOF'
# qianyu 1.1 LTS 使用教程

> 蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

## 1. 启动与安装

1. 将 `qianyu-1.1-amd64.iso` 写入 U 盘（推荐 Ventoy 或 `dd` / Rufus）或挂载到虚拟机光驱。
2. 开机后出现 qianyu 启动菜单，默认选项为“**启动或安装 qianyu 1.1 LTS**”：
   - 等待倒计时结束自动进入 **Live 桌面**（免登录，直接体验）；
   - 进入桌面后，双击桌面上的“**安装 qianyu 到硬盘**”或运行 `calamares` 启动安装器；
   - 安装过程选择语言（中文）、磁盘分区，创建用户名与密码（密码可任意设置，日常不强制输入）。
3. 安装完成后重启，进入硬盘上的 qianyu 系统。

## 2. 桌面（现代可爱简约 · Win11 风格布局）

- 界面为现代可爱简约风格：马卡龙粉紫渐变云朵泡泡壁纸、圆角窗口、玫瑰粉（#E86396）强调色、Noto Sans CJK SC 字体。
- 底部为**居中悬浮圆角任务栏**：左侧是开始菜单（粉色 qianyu 图标），中间是常用应用与任务图标（Firefox、文件管理器、终端、系统设置、系统手册），右侧是系统托盘、输入法与 24 小时极简时钟（HH:mm）。
- 开始菜单：点击任务栏左侧 qianyu 图标或按 `Meta` 键；可搜索程序（如输入“firefox”“终端”）。
- 桌面默认只有四个图标：回收站、文件管理器、终端、Firefox 浏览器。
- 桌面右键 → “桌面与壁纸” 可更换壁纸；系统设置 → 外观 可切换明暗主题或更换配色方案（`系统设置 → 颜色`，默认 `qianyu 可爱简约`）。
- 系统设置 → 关于本机 显示 qianyu 1.1 版本与公司信息。
- 桌面“qianyu 系统手册”图标会用浏览器打开中文图文手册 `manual.html`。

## 2.1 驱动与硬件（全内置）

- WiFi：Intel / Realtek / MediaTek / Atheros / Broadcom 等固件已内置，桌面右下角网络图标选择热点输入密码即可连接（`nmcli device wifi list` 可命令行查看）。
- 蓝牙：打开“系统设置 → 蓝牙”配对耳机/鼠标/键盘（`bluetoothctl` 可命令行操作）。
- 触控板：支持轻触点击、双指滚动、手势；`系统设置 → 输入设备 → 触控板` 可调节。
- USB：U 盘/移动硬盘（exFAT、NTFS、FAT32、ext4）即插即用，自动挂载。
- 显卡/声卡：Mesa、Intel/AMD 开源驱动与 linux-firmware 已内置；NVIDIA 独立显卡可在“附加驱动”或 `sudo ubuntu-drivers install` 安装。
- 打印机：连接 USB 打印机后打开“系统设置 → 打印机”（KDE 打印管理）即可添加；网络打印机自动发现（IPP/AirPrint），或 `lpadmin` 命令行添加。扫描仪使用 SANE（`simple-scan` 等扫描软件）。

## 2.2 检查驱动状态

```bash
qianyu module status 80-drivers    # WiFi/蓝牙/USB/触控板/固件/微码总览
qianyu module status 85-printing   # 打印机与扫描仪状态
```

## 3. Linux 命令

全部 Linux 命令保留。打开“Konsole 终端”（任务栏/开始菜单/桌面图标）或 `Ctrl+Alt+T`：

```bash
ls /home            # 查看用户目录
uname -a            # 查看内核
sudo apt update     # 更新软件源（open 模式下无需密码）
```

常用系统管理命令：

```bash
qianyu info               # 系统与公司信息
qianyu doctor             # 系统自检
qianyu module list        # 查看功能模块
qianyu docs TUTORIAL      # 阅读本教程
```

## 4. 火狐浏览器（Firefox）

- 开始菜单或任务栏打开 Firefox；默认主页为 https://qy69.cn。
- 通过 Mozilla 官方 APT 源安装（deb 版），可在“关于 Firefox”中查看版本，`sudo apt update && sudo apt upgrade` 可随系统更新。
- 系统 DNS 由 NetworkManager + systemd-resolved 自动配置（`/etc/resolv.conf → /run/systemd/resolve/stub-resolv.conf`），并内置 `223.5.5.5`、`119.29.29.29` 兜底 DNS。
- 若无法打开网页，可在终端检查：`resolvectl status`、`ping -c 2 qy69.cn`、`nmcli device status`。

## 5. 安装 deb 软件包

方法一（推荐，自动处理依赖）：

```bash
sudo apt install ./软件包.deb
```

方法二：

```bash
sudo dpkg -i 软件包.deb
sudo apt -f install      # 补齐依赖
```

也可以双击 .deb 文件用“Discover”安装。

## 6. 运行 Windows 轻量 exe 应用（Wine）

- 双击 .exe 文件，或在终端：

```bash
qianyu exe 程序.exe
# 等价于：
wine 程序.exe
```

- 首次运行会自动创建 Wine 前缀 `~/.wine`（约需几十秒）。
- 说明：Wine 适合**轻量** Windows 程序（记事本、小型工具、老版办公软件等）；依赖 .NET 新版本、DirectX 12 大型游戏或内核驱动的程序可能无法运行，这是 Wine 的客观限制。
- 查看状态：`qianyu module status 30-wine-exe`

## 7. 运行 Android APK 应用（Waydroid · 已内置安卓环境）

系统已内置安卓离线镜像（LineageOS 20 / Android 13，VANILLA 版），**无需用户自己安装环境，也无需联网下载**：

```bash
qianyu apk status               # 查看状态（"已初始化" 或 "运行中" 即为就绪）
qianyu apk install 应用.apk     # 安装 APK（若尚未初始化会自动完成初始化）
qianyu apk launch               # 打开安卓界面（或开始菜单“Android 应用”）
```

- 首次开机时 `qianyu-firstboot` 会自动执行 `waydroid init`（使用内置镜像，离线完成）；也可手动运行 `qianyu apk init` 立即初始化。
- Waydroid 需要 Wayland 显示协议；qianyu 默认 X11 桌面已内置嵌套 Wayland 合成器（weston），执行 `qianyu apk launch` 或开始菜单“Android 应用”即可在窗口里显示安卓界面。
- 若提示缺少 binder 模块，执行 `sudo modprobe binder_linux`；系统已配置开机自动加载。
- 需要 Google 服务的应用可另行初始化 GAPPS 版（体积更大，需联网）。

## 8. 中文输入法（开源，可更换）

- 默认：**Fcitx5 + Rime 朙月拼音（简体）**，开箱即用，按 `Ctrl+空格` 切换中/英文。
- 若首次进入桌面候选框未出现，按一次 `Ctrl+空格` 或重新登录桌面即可。
- 查看状态与已安装输入法：`qianyu im get`
- 一键切换：

```bash
qianyu im set rime          # Fcitx5 + Rime（默认）
qianyu im set pinyin        # Fcitx5 中文拼音（智能拼音）
sudo qianyu im set ibus-rime    # IBus + Rime
sudo qianyu im set ibus-pinyin  # IBus 拼音
```

- 也可以打开“系统设置 → 输入法”图形化更换；Rime 方案可在 `~/.config/fcitx5/rime/` 自定义。

## 9. 密码与免密策略

- 系统默认**不强制**开机密码和日常操作的密码验证：自动登录桌面、`sudo` 免密、关机重启免密。
- 想恢复严格密码验证（需要输入密码）：

```bash
sudo qianyu password-policy strict
```

- 想重新关闭强制密码：

```bash
sudo qianyu password-policy open
```

- 查看当前策略：`qianyu password-policy`

## 10. 设置环境变量

```bash
qianyu env set JAVA_HOME /usr/lib/jvm/java-21-openjdk-amd64   # 当前用户
sudo qianyu env set --system EDITOR vim                        # 系统级
qianyu env list                                                # 查看
qianyu env unset JAVA_HOME                                     # 删除
```

- 重新登录后所有图形程序与终端生效；当前终端立即生效可执行 `export JAVA_HOME=...` 或 `eval "$(qianyu env shell)"`。
- 也可以直接编辑 `~/.config/environment.d/qianyu.conf`（用户级）或 `/etc/environment.d/90-qianyu.conf`（系统级）。

## 11. 模块化维护

```bash
qianyu module list                    # 列出模块与状态
qianyu module status 10-password-policy
qianyu module apply 50-desktop-theme  # 重新应用现代可爱简约主题
```

- 模块文件位于 `/etc/qianyu/modules/*.sh`，每个模块自带 `apply` 与 `status` 两个动作，可单独修改、替换、注释。
- 升级系统：`sudo apt update && sudo apt upgrade`。

## 12. 常见问题

| 问题 | 解决方法 |
| --- | --- |
| 火狐打不开网页 | 终端执行 `resolvectl status` 查看 DNS；确认网络已连接（`nmcli device status`）；系统已内置兜底 DNS |
| exe 双击没反应 | 在终端运行 `qianyu exe 程序.exe` 查看 Wine 报错；确认是轻量 32/64 位程序 |
| APK 安装提示未初始化 | 运行 `qianyu apk init`（使用内置镜像，无需联网），或重启系统等待首次初始化完成 |
| 输入法不出候选框 | 按 `Ctrl+空格` 切到中文；`qianyu im set rime` 后重新登录；`fcitx5-diagnose` 排查 |
| Waydroid 无法启动 | `lsmod | grep binder` 确认模块已加载；查看 `/tmp/qianyu-waydroid-ui.log`；确认 `qianyu apk status` 已初始化 |
| 桌面右键/系统设置显示英文 | 确认系统语言为中文（`locale` 显示 zh_CN.UTF-8）；本版已修复 |
| 想改回需要密码 | `sudo qianyu password-policy strict` |
| 忘了密码 | 默认免密 sudo，直接 `sudo passwd 用户名` 重设 |
| 需要更多软件 | `sudo apt install 软件名`（Ubuntu 24.04 全部软件源可用） |

## 13. 反馈与支持

- 公司：蒙阴乾羽网络科技有限公司
- 邮箱：qy@qycn.cc
- 官网：https://qy69.cn
EOF

cat > $R/etc/qianyu/AGENTS.md <<'EOF'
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
EOF

echo DOCS_MD_OK