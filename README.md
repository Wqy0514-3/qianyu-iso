# qianyu-iso · qianyu（乾羽）1.1 LTS

> 现代 · 可爱 · 简约的中文 Linux 桌面发行版
> 出品：**蒙阴乾羽网络科技有限公司** · 邮箱：qy@qycn.cc · 官网：https://qy69.cn

qianyu 基于 **Ubuntu 24.04 LTS（Noble）** 与 **KDE Plasma 5.27** 深度定制：保留完整 Linux 命令与 apt 生态，预装 Firefox、Wine、Waydroid（离线安卓镜像内置）、Fcitx5 + Rime 中文输入法，全中文界面，默认不强制密码，模块化设计，所有定制文件都集中在 `overlay/` 与 `scripts/` 中，便于二次开发与维护。

## 特性一览

| 类别 | 说明 |
| --- | --- |
| 桌面体验 | 马卡龙粉紫「现代可爱简约」主题、Win11 风格居中悬浮任务栏、中文用户目录；桌面默认仅 4 个图标：回收站、文件管理器、终端、Firefox；自带游戏全部移除 |
| 全中文 | 系统、右键菜单、系统设置各页面、终端菜单、系统手册均为中文；「系统设置 → 关于此系统」展示乾羽公司与系统信息（已移除 KDE 自带「用户反馈」模块） |
| 浏览器 | Firefox：首启为中文搜索主页并恢复上次会话（不默认打开官网）、粉色主题、窗口按钮清晰可见；已修复 DNS 联网，关闭全部遥测 |
| 安卓应用 | 内置 Waydroid 离线镜像（无需联网下载环境）。**双击 `.apk` 即安装并自动生成桌面快捷方式**；右键快捷方式可「打开应用 / 卸载应用 / 权限管理」 |
| Windows 应用 | 预装 Wine。**双击 `.exe` 快速安装**（每个应用独立 WINEPREFIX，互不干扰）并生成桌面快捷方式；右键快捷方式可「打开应用 / 卸载应用 / 打开安装目录」 |
| 软件包 | 支持 `.deb`（`sudo apt install ./xxx.deb` 或双击） |
| 输入法 | 开源 Fcitx5 + Rime（默认），可一键切换到拼音 / IBus 等（`qianyu im set`） |
| 密码策略 | 默认 `open`：开机自动登录，日常操作不强制输入密码；可随时切换 `strict`（`qianyu password-policy strict`） |
| 驱动与固件 | 内置 linux-firmware、WiFi / 蓝牙 / USB / 笔记本触控板 / 显卡 / 声卡驱动微码，CUPS 打印与扫描驱动全量预装 |
| 模块化 | 每个功能是 `/etc/qianyu/modules/` 下的独立脚本，`qianyu module list/status/apply` 管理 |
| 环境变量 | `qianyu env set/unset/list`，支持用户级 `~/.config/environment.d` 与系统级 `/etc/environment.d` |
| Agent 友好 | 系统介绍与教程写入 `/usr/share/qianyu/docs/`（SYSTEM / TUTORIAL / MODULES / AGENT-GUIDE / manual.html）及 `/etc/qianyu/AGENTS.md`，可被 Agent 直接读取 |
| 公司信息 | 蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn（写入 os-release、lsb-release、issue、关于此系统、Plymouth 与安装器品牌） |

## 目录结构

```
overlay/   直接叠加到 Ubuntu 根文件系统的全部定制文件（/etc、/usr 等）
scripts/   构建与各轮修复脚本（build-in-wsl.sh 为构建入口：extract → unsquash → chroot → overlay → repack → mkiso）
docs/      qianyu 交付说明（修复清单、验证记录、已知边界、校验值）
vm/        调试用 VirtualBox 截图
```

## 构建方法（WSL2 + Debian）

1. 准备 Ubuntu 24.04 LTS 基础 ISO，放到构建目录 `/root/qianyu-build/base.iso`；
2. 在 WSL 中执行：

```bash
cd /root/qianyu-build
bash scripts/build-in-wsl.sh extract
bash scripts/build-in-wsl.sh unsquash
bash scripts/build-in-wsl.sh chroot      # 安装依赖、语言包、Firefox、Wine、Waydroid、Fcitx5 等
bash scripts/build-in-wsl.sh overlay     # 应用 overlay/ 定制
bash scripts/build-in-wsl.sh repack      # 重新打包 squashfs
bash scripts/build-in-wsl.sh mkiso       # 生成 qianyu-1.1-amd64.iso
```

> 后续迭代请勿重跑 `all/overlay/chroot/unsquash`（会覆盖已定制的 rootfs），只需按 `scripts/r*-fixes.sh` 修改后执行 `repack` + `mkiso`。

## 虚拟机调试

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm qianyu --type gui
```

虚拟机配置：4 vCPU / 6 GB 内存 / vmsvga + 3D 加速 / USB 平板。安装器为中文图形向导（Calamares）。

## 许可

本项目定制脚本与配置文件以 **GPL-3.0-or-later** 发布（见 `LICENSE`）。系统包含的 Ubuntu、KDE Plasma、Firefox、Wine、Waydroid、Fcitx5、Rime 等组件遵循各自上游开源许可。

---

© 2026 蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn