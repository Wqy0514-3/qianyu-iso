# qianyu-iso · qianyu（乾羽）1.0.0

> 现代 · 可爱 · 简约的全中文 Linux 桌面发行版<br>
> 出品：**蒙阴乾羽网络科技有限公司** · 邮箱：qy@qycn.cc · 官网：https://qy69.cn<br>
> 构建：**Linux From Scratch 12.2（systemd）+ Linux 内核 6.8.12-qianyu**，从源码编译

qianyu OS 1.0.0 是真正从源码构建的中文桌面 Linux 发行版：界面、提示、右键菜单、设置、终端菜单、安装器与系统手册全面中文化；默认免密码免登录、不向外部服务器上报数据；内置 Firefox、Wine（轻量 EXE）、Waydroid（APK）、自研 DEB 安装器、开源中文输入法与全量硬件驱动固件。

## 立即获取

| 内容 | 位置 |
| --- | --- |
| 最终 ISO（BIOS + UEFI，试用体验 + 安装二合一） | `vm/qianyu/qianyu-1.0.0-amd64.iso`（3.44 GiB / 3,691,972,608 字节） |
| ISO SHA256 | `2d26c033f8a1996218e0c7322efd026265749b7d0591dd7f95928219eb40a180` |
| 微PE维护镜像 | `vm/pe/WePE_64_V2.3.iso`（官方微PE工具箱 64 位 V2.3，227,559,424 字节，SHA256 `1D96B132173489AADD6680531A0963E501907AB0C85CF2EFBCFD89BBBA57006F`） |
| PE + qianyu 双启动 U 盘 | Ventoy 1.1.19（GPT + exFAT），已写入 `qianyu-1.0.0-amd64.iso` 和 `WePE_64_V2.3.iso`，中文 Ventoy 菜单可选 PE 或 qianyu |
| 发布说明 / 交付文档 | [`qianyu-1.0.0-发布说明.md`](qianyu-1.0.0-发布说明.md)（同 `docs/qianyu-1.0.0-发布说明.md`） |
| VirtualBox 调试虚拟机 | `vm/qianyu/qianyu.vbox`（虚拟机名 `qianyu`） |
| 验证截图 | `docs/screenshots/` |
| 构建进度记录 | `docs/LFS-progress.md` |

## 特性一览

- **全中文体验**：桌面、右键菜单、设置、终端、安装器、系统手册均为中文；面向不会英文的普通用户。
- **现代可爱简约**：浅色莓粉主题为默认，可切换深色壁纸；自研 Rust 桌面壳与统一窗口组件。
- **默认桌面**：仅回收站、浏览器、文件管理器、终端 4 个图标；无内置游戏；试用桌面额外显示「安装 qianyu」。
- **保留 Linux 命令**：bash、coreutils、util-linux、iproute2、systemd 等完整终端环境。
- **火狐浏览器**：默认中文搜索主页、恢复上次未关闭会话、修复联网与窗口按钮。
- **Windows 应用**：内置 Wine 9.0 与 `qianyu-exe`，双击 `.exe` 安装并创建桌面快捷方式，右键卸载。
- **安卓应用**：内置 Waydroid 离线镜像与 `qianyu-apk`，双击 `.apk` 安装，桌面右键支持打开 / 权限管理 / 卸载。
- **DEB 软件包**：自研 `qianyu-deb` 中文安装器，双击 `.deb` 安装并登记卸载信息。
- **中文输入法**：默认内置开源 Fcitx5 中文拼音输入法，开机即中文拼音状态，候选窗为 qianyu 莓粉主题；按 Ctrl+空格 切换中英文，可在设置中更换。
- **免密码 / 免登录**：开机自动登录，日常操作不强制密码；需要时由用户在设置中自行开启。
- **隐私**：不需要账号登录，不向任何外部服务器上报数据。
- **模块化**：功能按 `/etc/qianyu/modules/` 独立组织，便于维护、启停与二次开发。
- **环境变量**：支持 `/etc/environment`、`/etc/qianyu/env.d/*.sh`、`~/.qianyu/env.sh` 与 `qianyu env` 命令。
- **全量驱动固件**：内核模块 + 1.4 GiB `linux-firmware`，覆盖 WiFi、蓝牙、USB、触控板、显卡、声卡、摄像头、打印机等。
- **开源显卡驱动**：内核已启用 amdgpu / radeon / i915 / nouveau，Mesa 24.2.4 用户态已编入 radeonsi（AMD GCN+）、crocus（Intel Gen4-7.5）、nouveau（NVIDIA）及 swrast/llvmpipe、svga 驱动；GRUB 预置 `nomodeset` 安全 fallback 启动项。
- **Agent 可读文档**：`/usr/share/qianyu/docs/` 下提供系统介绍、使用教程与 Agent 开发指南。
- **安装器**：Rust 编写的中文图形安装器 `qianyu-install`，自动创建 GPT 三分区（BIOS 启动分区 + 64 MiB EFI 分区 + ext4 根分区），支持 BIOS / UEFI 双启动。

## 仓库结构

| 目录 | 说明 |
| --- | --- |
| `desktop/` | 自研 Rust 桌面组件（`qianyu-ui`、`qianyu-desktop`、`qianyu-install`、`qianyu-term`、`qianyu-deb`、`qianyu-exe`、`qianyu-apk` 等） |
| `scripts/` | LFS 构建脚本、固件注入、Rust 组件构建、raw 镜像与最终 ISO 构建脚本 |
| `system-files/` | 系统定制文件（配置、主题、模块、文档、工具入口等），由同步脚本注入 LFS |
| `docs/` | 发布说明、LFS 构建进度、路线图、验证截图 |
| `vm/` | 虚拟机配置与最终 ISO（大文件按仓库策略管理） |
| `overlay/` | 早期定制方案归档（当前 1.0.0 以 `desktop/` + `scripts/lfs-*.sh` + `system-files/` 为准） |

## 从源码构建

在 Debian / WSL Debian（root）中执行：

```bash
# 编译 Rust 桌面组件与安装器
bash scripts/build-desktop.sh qianyu-install qianyu-desktop

# 生成最终 ISO（SquashFS + busybox initramfs + ESP + 中文 GRUB 混合 ISO）
bash scripts/lfs-iso-build.sh
# 复用 SquashFS 缓存仅重建 initramfs / ISO：
SKIP_SQUASH=1 bash scripts/lfs-iso-build.sh

# 重新生成已安装态 raw 镜像
bash scripts/lfs-image-build.sh
```

构建产物位于 `/root/qianyu-lfs/iso/qianyu-1.0.0-amd64.iso` 与 `/root/qianyu-lfs/images/qianyu-1.0.0.raw`。

## 使用与安装

1. 用 `qianyu-1.0.0-amd64.iso` 启动电脑（实体机写入 U 盘；VirtualBox 挂载到光驱）。
2. 在中文 GRUB 菜单选择「启动 qianyu OS 1.0.0（试用体验，不修改硬盘）」或「安装 qianyu OS 1.0.0 到硬盘（自动打开安装器）」。
3. 在安装器中选择目标磁盘 → 下一步 → 确认清空并安装 → 完成后重启电脑。
4. 详细教程见系统内 `/usr/share/qianyu/docs/02-使用教程.md` 与 [`qianyu-1.0.0-发布说明.md`](qianyu-1.0.0-发布说明.md)。

### PE + qianyu 双启动 U 盘（Ventoy）

1. U 盘插入电脑，开机选择从 U 盘启动（BIOS/UEFI 均可；如开启 Secure Boot 可临时关闭或按提示登记 MOK）。
2. Ventoy 中文菜单选择 **qianyu OS 1.0.0（安装 / 试用）** → 二级菜单选择 **Boot in normal mode** → 进入试用桌面，双击「安装 qianyu」安装到硬盘。
3. 需要维护 Windows 时，选择 **微PE工具箱 64位 V2.3（电脑维护 PE）** → **Boot in normal mode** → 进入微PE桌面。
4. 注意：qianyu 条目不要选 `Boot in grub2 mode`；详细说明见发布说明 3.5 节。

## 开源仓库

- Gitee：https://gitee.com/qywangluokeji/qianyu-iso
- GitHub：https://github.com/Wqy0514-3/qianyu-iso

## 公司信息

**蒙阴乾羽网络科技有限公司**<br>
邮箱：qy@qycn.cc · 官网：https://qy69.cn

许可证与第三方开源组件声明见 `LICENSE` 及系统内「系统设置 → 关于 → 开源软件」。