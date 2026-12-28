# qianyu 模块说明（MODULES）

qianyu 采用模块化设计：每个功能一个独立脚本，位于 `/etc/qianyu/modules/`，由 `/usr/bin/qianyu` 统一调用。

## 目录结构

```
/etc/qianyu/
├── qianyu.conf              主配置（版本、厂商、模块目录、密码策略开关）
├── manifest.json            机器可读系统清单（Agent 优先读取）
├── AGENTS.md                Agent 入口说明
├── policy.conf              密码策略状态（open / strict）
├── templates/               桌面主题模板（Win11 风格布局与外观）
└── modules/
    ├── 00-branding.sh       品牌标识
    ├── 10-password-policy.sh 密码策略
    ├── 20-input-method.sh   中文输入法
    ├── 30-wine-exe.sh       exe 运行环境（Wine）
    ├── 40-waydroid-apk.sh   APK 运行环境（Waydroid）
    ├── 50-desktop-theme.sh  现代简约桌面主题（Win11 风格布局 · 马卡龙粉紫 · 可爱简约）
    ├── 60-envvars.sh        环境变量支持
    ├── 70-docs.sh           系统介绍/教程/Agent 文档
    ├── 80-drivers.sh        硬件驱动与固件（WiFi/蓝牙/USB/触控板/显卡/声卡）
    └── 85-printing.sh       打印机与扫描仪（CUPS + 全套驱动）
/usr/bin/qianyu             统一管理命令
/usr/lib/qianyu/qianyu-firstboot.sh  首次启动初始化（systemd: qianyu-firstboot.service）
/usr/share/qianyu/docs/     系统文档（SYSTEM.md、TUTORIAL.md、MODULES.md、AGENT-GUIDE.md）
/var/lib/qianyu/            模块运行状态
```

## 模块约定

每个模块脚本都支持两个动作：

- `bash /etc/qianyu/modules/XX-名字.sh apply` —— 应用（启用）该功能
- `bash /etc/qianyu/modules/XX-名字.sh status` —— 查看状态

通过 `qianyu module list` 查看全部模块与状态，`qianyu module apply <名称>` 重新应用。

## 各模块职责

### 00-branding.sh —— 品牌
负责 `/usr/lib/os-release`、`/etc/lsb-release`、`/etc/issue`、`/etc/motd` 等品牌信息（qianyu / 蒙阴乾羽网络科技有限公司 / qy@qycn.cc / qy69.cn）。

### 10-password-policy.sh —— 密码策略
- `open`（默认）：`/etc/sudoers.d/90-qianyu-nopasswd`（sudo 免密）、`/etc/polkit-1/rules.d/49-qianyu-nopasswd.rules`（polkit 免密）、`/etc/sddm.conf.d/20-qianyu-autologin.conf`（自动登录）。
- `strict`：删除以上三个文件，恢复 Ubuntu 默认密码验证。

### 20-input-method.sh —— 输入法
管理 Fcitx5 + Rime（默认）/ Fcitx5 拼音 / IBus Rime / IBus 拼音。配置文件：`~/.config/fcitx5/profile`、`~/.config/fcitx5/rime/default.custom.yaml`、`~/.config/environment.d/im.conf`。系统级默认：`/etc/default/im-config`（IM_CONFIG_DEFAULT_MODE=fcitx5）与 `/etc/environment.d/10-qianyu.conf`。

### 30-wine-exe.sh —— exe（Wine）
Wine 预装（含 i386 支持）；`.exe` 关联到 `wine.desktop`；运行入口 `qianyu exe <程序.exe>`。

### 40-waydroid-apk.sh —— APK（Waydroid）
Waydroid 预装；系统内置离线安卓镜像（`/usr/share/waydroid-extra/images/system.img` + `vendor.img`，LineageOS 20 / Android 13 VANILLA），首次开机由 `qianyu-firstboot` 自动离线执行 `waydroid init`（`waydroid` 会自动识别预置镜像路径，无需联网下载）。`/etc/modules-load.d/qianyu-waydroid.conf` + `/etc/modprobe.d/qianyu-waydroid.conf` 开机加载 binder 模块；`qianyu apk init/install/status/launch` 管理，`waydroid-container.service` 已设为开机启用。

### 50-desktop-theme.sh —— 现代可爱简约主题
- 主题包：`/usr/share/plasma/look-and-feel/org.qianyu.win11`（qianyu 现代可爱简约：马卡龙粉紫渐变 Splash、圆角窗口 BorderSize=Normal、悬浮圆角居中任务栏、玫瑰粉强调色）
- 配色方案：`/usr/share/color-schemes/qianyu.colors`（粉色系可爱简约，`[KDE] contrast=4`，选中色 244,138,178）
- 字体：Noto Sans CJK SC；图标：Breeze；窗口装饰：Breeze（圆角标题栏）
- 模板：`/etc/qianyu/templates/kdeglobals.append`（外观）、`/etc/qianyu/templates/kwinrc.append`（窗口圆角/毛玻璃）
- 壁纸：`/usr/share/wallpapers/qianyu/`（马卡龙粉紫云朵泡泡壁纸）
- 开机画面：Plasma Splash `contents/splash/Splash.qml` + Plymouth 主题 `/usr/share/plymouth/themes/qianyu/`（已写入 casper initrd）；登录界面：SDDM `kubuntu` 主题 + qianyu 壁纸
- 首次登录自动应用（`/etc/skel/.config/autostart/qianyu-firstlogin.desktop`），也可 `qianyu module apply 50-desktop-theme` 重新应用。

### 80-drivers.sh —— 硬件驱动与固件
全量内置 `linux-firmware` 固件（Intel/Realtek/MediaTek/Atheros/Broadcom/AMD/NVIDIA 等 WiFi、蓝牙、显卡、声卡固件）、`firmware-sof-signed`（笔记本音频 DSP）、`intel-microcode` / `amd64-microcode`（CPU 微码）；用户态驱动栈：NetworkManager + wpa_supplicant + wireless-regdb + iw（WiFi）、bluez + bluedevil（蓝牙）、libinput + xserver-xorg-input-all + libwacom（触控板/鼠标/键盘/触摸屏/数位板）、exfatprogs + ntfs-3g + udisks2（USB 移动存储）、usbutils + pciutils（诊断）、dkms + linux-headers-generic（第三方驱动编译）、fprintd（指纹）。查看本机驱动状态：`qianyu module status 80-drivers`。

### 85-printing.sh —— 打印机与扫描仪
`cups` + `cups-filters` + `printer-driver-all` + `printer-driver-gutenprint` + `printer-driver-postscript-hp` + `hplip` + `print-manager`（KDE 打印管理）+ `system-config-printer` + `sane-utils` + `sane-airscan`；支持 USB 直连打印机、网络 IPP/AirPrint（Avahi）打印机与惠普/佳能/爱普生/兄弟等常见品牌。查看：`qianyu module status 85-printing`。

### 60-envvars.sh —— 环境变量
`~/.config/environment.d/qianyu.conf`（用户级）、`/etc/environment.d/90-qianyu.conf`（系统级）；`/etc/profile.d/qianyu.sh` 让终端登录 shell 同步读取；`qianyu env` 提供 list/set/unset/shell。

### 70-docs.sh —— 文档
文档位于 `/usr/share/qianyu/docs/`：`SYSTEM.md`（系统介绍）、`TUTORIAL.md`（使用教程）、`MODULES.md`（模块说明）、`AGENT-GUIDE.md`（Agent 指南）、`manual.html`（中文图文手册，桌面“qianyu 系统手册”图标用浏览器打开）；`/etc/qianyu/AGENTS.md` 为 Agent 入口，`/etc/qianyu/manifest.json` 为机器可读清单。

## 二次开发

新增功能模块：在 `/etc/qianyu/modules/` 新建 `XX-名称.sh`（顶部写 `# DESCRIPTION: 描述`，实现 apply/status 两个 case 分支），无需修改主程序即可被 `qianyu module` 识别。