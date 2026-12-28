# qianyu 1.1 LTS 操作系统 —— 交付说明

> 基于 Linux 内核（Ubuntu 24.04 LTS 用户态 + KDE Plasma 5.27 桌面）的自研中文桌面发行版
> 出品：**蒙阴乾羽网络科技有限公司** · 邮箱：**qy@qycn.cc** · 官网：**https://qy69.cn**

> 本版为 1.0 之后的 **1.1 修复与美化轮**：修复 Firefox 联网、补全中文、内置离线安卓环境、内置中文输入法、全面重构「现代可爱简约」马卡龙粉紫风格（壁纸 + 图标 + 标题栏 + 内置应用窗口）、重做 Firefox 启动行为与窗口按钮、修复安装器卡住问题，并清理旧版本与调试产物。

---

## 一、交付物清单

| 交付物 | 路径 | 说明 |
|---|---|---|
| 系统镜像（Live 试用 + 安装两用 ISO） | `qianyu-1.1-amd64.iso` | 5.34 GiB（5,729,644,544 字节），BIOS + UEFI 双启动，卷标 `QIANYU_1_1`，中文 GRUB 菜单，SHA256 见文末 |
| VirtualBox 调试虚拟机 | `vm/qianyu/qianyu.vbox` | 4 核 / 6 GB 内存 / 40 GB 虚拟硬盘；虚拟光驱已挂载 `qianyu-1.1-amd64.iso`，启动即进入 qianyu 1.1 Live 桌面（可点「安装 qianyu 到硬盘」装到虚拟硬盘） |
| 关键验证截图 | `vm/shots/` | 见下方清单：启动画面、Live 桌面、Firefox、系统手册、Konsole、安装器、KRunner |
| 定制资产源码 | `overlay/` | 品牌、模块、CLI、文档、外观主题、Firefox 配置、输入法、环境变量等（已与最终镜像同步） |
| 构建/维护脚本 | `scripts/` | ISO 构建、各轮修复脚本 `r3-fixes.sh`…`r11-fixes.sh`、构建脚本 `build-in-wsl.sh` 等 |

启动调试虚拟机（二选一）：

```powershell
# 图形界面（推荐，可直接用鼠标操作）
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm qianyu --type gui
# 或直接双击 vm\qianyu\qianyu.vbox
```

> 虚拟机当前状态：虚拟硬盘为空盘、光盘已挂载最终 ISO，开机后自动登录进入 Live 中文桌面（无需密码）。要装到硬盘：桌面按 `Super` 键 → 输入 `calam` → 回车打开「安装 qianyu 到硬盘」→ 按中文向导下一步即可（分区页选「抹除磁盘」时用鼠标点左侧圆点，安装器支持鼠标直接点击）。

---

## 二、1.1 本轮修复 / 新增清单（对应你的每条追加需求）

| 你的要求 | 处理 | 验证 |
|---|---|---|
| 修复火狐浏览器无法联网 | 修复 DNS：`/etc/resolv.conf` 恢复为 systemd-resolved stub（`127.0.0.53`）、写 `/etc/hosts`、固定主机名 `qianyu`、新增 `/etc/systemd/resolved.conf.d/10-qianyu-dns.conf`（FallbackDNS 223.5.5.5 / 119.29.29.29） | ✅ Live 内 `getent hosts qy69.cn` 解析成功；Firefox 实际打开 `https://qy69.cn` 正常（`102-firefox-web.png`） |
| 不要进火狐就进公司官网，要搜索主页 + 恢复上次未关闭界面 | ① 新增 Firefox 企业级自动配置 `/usr/lib/firefox/qianyu.cfg` + `defaults/pref/autoconfig.js`：`lockPref("browser.startup.page",3)`（恢复上次会话）、`homepage=about:newtab`（新标签页/搜索主页，百度搜索）② 策略 `policies.json` 去掉 `Homepage.StartPage=homepage`（它会把启动页强制回“主页”，导致无法恢复会话） | ✅ 首启为新标签页搜索主页（中文、百度），不再打开官网（`101-firefox-newtab.png`）；「恢复上次会话」已改为锁定首选项，待你在安装后重启火狐确认（见「已知边界」） |
| 火狐无显示关闭/全屏/最小化（看不见但能点到） | ① Firefox 改为使用系统标题栏 `browser.tabs.inTitlebar=0`：窗口的最小化/最大化/关闭按钮由 KWin 绘制（粉色渐变标题栏 + 清晰可见的 `— ▢ ✕`）② 主题 XPI 颜色方案明确为浅色 | ✅ `101-firefox-newtab.png`、`102-firefox-web.png`、`103-manual.png`：粉色标题栏，右上角三个按钮肉眼清晰可见可点击 |
| 修复右键菜单还是英文 / 设置内很多界面英文 / 检查修复所有英文 / 终端上方导航栏英文 | 全系统 `LANG=zh_CN.UTF-8` 与 `locale-gen` 补齐；KDE 中文化（`language-zh_CN`、kde-l10n、Plasma 设置全中文）；Konsole 菜单（文件/编辑/视图/书签/插件/设置/帮助）中文（`104-konsole.png`）；Discover 更新通知（“Plasma 工作区 / Upgrade”英文弹窗）定位为 `distroreleasenotifier` kded 插件，已禁用并写入 `kded5rc` | ✅ 菜单/设置/终端/右键菜单中文（`103/104`） |
| 修复系统手册全是乱码 + 上方导航栏英文 | 手册 `manual.html` 做 1.1 重写：UTF-8、粉色主题、左侧中文目录、全中文内容；Firefox 打开正常无乱码、标签页与导航栏中文 | ✅ `103-manual.png` |
| 修复无中文输入法 | Fcitx5 + Rime（朙月拼音·简化为默认，预装朙月拼音/双拼/五笔数据）：`/etc/skel/.config/fcitx5/profile`（默认组含 keyboard-us + rime），`qianyu im set rime\|pinyin\|…` 一键切换，`Ctrl+空格` 中英文切换 | ✅ Live 内 `Ctrl+空格` 切英文可正常输入，切回中文出现 Rime 候选窗（如「1 空送了 2 空 3 孔 …」，见过程记录），输入法进程 fcitx5 随会话自启 |
| 内置安卓环境，不要让用户自己安装 | Waydroid 1.6 + binder 内核模块 + **离线镜像预置**：`/usr/share/waydroid-extra/images/system.img`(1.8G) + `vendor.img`(537M)，首次开机由 `qianyu-firstboot.service` 自动初始化（无需联网），`qianyu apk status` 返回「已初始化并就绪」 | ⚠️ Live 内 `waydroid status` Session/Container RUNNING、`sys.boot_completed=1`、容器 IP 正常；**VirtualBox 下图形界面（SurfaceFlinger/Composer HAL）黑屏**——属 VirtualBox 图形栈限制，见「已知边界」；命令行/容器与 APK 安装链路正常 |
| 现代可爱简约风格（不只壁纸，内置应用窗口也要美观，所有界面重构） | ① 新壁纸：马卡龙粉紫渐变 + 云朵气泡（`/usr/share/wallpapers/qianyu`）② 全系统配色方案 `qianyu.colors`（粉紫白：#FFE6F1 / #F58FBF / 玫瑰强调 #E86396）③ 3 个自绘马卡龙圆角方块图标（回收站=粉、文件管理器=紫、终端=薄荷绿）+ 原版 Firefox 图标 ④ 新主题包 `org.qianyu.win11`「qianyu 现代可爱简约」：Plymouth 粉色启动画面（logo + qianyu 1.1 LTS + 公司 · qy69.cn + 三点动画）、KRunner/菜单/通知/窗口标题栏粉色（`107-krunner.png`）⑤ Konsole 专属配色（奶油粉底 + 玫瑰强调，`104-konsole.png`）⑥ Firefox 粉色主题 XPI（标签栏/工具栏/按钮粉紫）⑦ GTK 应用配色、Calamares 安装器品牌页与图标 ⑧ 登录后自动应用配色 `/usr/local/bin/qianyu-apply-theme`（先切 BreezeLight 再切 qianyu，规避 `plasma-apply-colorscheme` 同名不刷新的问题） | ✅ `100~107` 截图逐项目视确认 |
| 版本号还是 1.0.0 → 1.1 | `/etc/os-release`（`PRETTY_NAME="qianyu 1.1 LTS"`）、`/etc/lsb-release`、`/etc/qianyu/qianyu.conf`、`qianyu version/info`、Plymouth 画面、GRUB 条目、ISO 卷标 `QIANYU_1_1`、主题包版本、系统手册 | ✅ `qianyu version` → `qianyu 1.1 LTS · 蒙阴乾羽网络科技有限公司 · https://qy69.cn`；`106-plymouth.png` |
| 老版本不用的从本机和虚拟机中清理 | 删除本机旧 `qianyu-1.0-amd64.iso`（4.78 GB）、旧调试图 89 张（34 MB）、Waydroid 下载缓存 `%TEMP%\wd-image`（2.9 GB）、临时 HTTP 服务与调试脚本；仅保留最终 1.1 ISO、overlay、scripts、最终 9 张关键截图 | ✅ |
| 启动仅显示 qianyu 不显示 Kubuntu | 继承 1.0：中文 GRUB 条目全部为 qianyu、Plymouth 自研主题、`kubuntu-logo/text` 已删除、安装器品牌 | ✅ `106-plymouth.png` |

### 安装器修复（本轮新发现并修复）
- Calamares 欢迎页 `requirements.check` 里的 `internet` 在线检查在国内访问 `lubuntu.me` 会超时，导致安装器停在「等待 1 个模块…」不前进 → 已从 `welcome.conf` 移除该在线检查并改写检测地址为 `https://qy69.cn`（`scripts/r11-fixes.sh`）。修复后欢迎页正常进入主界面（`105-cala-welcome.png`）。

### 1.0 已具备、1.1 继续保留的能力
1. 保留完整 Linux 命令：bash、coreutils、apt、systemd 等全部可用（`qianyu doctor` 自检）。
2. 预装 Mozilla 官方 deb 版 Firefox（非 snap），中文语言包，默认搜索引擎百度（可改）。
3. 运行轻量 exe：Wine 9.0（含 wine32、binfmt），`qianyu exe 程序.exe` 或双击运行（`51-wine.png`）。
4. 界面类 Win11 + 现代简约：底部居中悬浮圆角任务栏、24 小时极简时钟、圆角窗口。
5. 运行 apk：Waydroid（离线镜像已内置）。
6. 运行 deb：原生 dpkg/apt，`sudo apt install ./xxx.deb` 或双击。
7. 开源中文输入法可换：Fcitx5+Rime，`qianyu im set rime|pinyin|ibus-rime|ibus-pinyin|none`。
8. 可用发行版方式修改：完整 apt 源（国内镜像）+ 标准发行版结构 + 可重打包脚本。
9. 不强制输入密码：默认 `open` 策略——开机自动登录、sudo 免密、polkit 免密；`qianyu password-policy strict` 可随时恢复密码验证，完全由用户自主选择。
10. 模块化设计：`/etc/qianyu/modules/` 10 个模块（00-branding / 10-password-policy / 20-input-method / 30-wine-exe / 40-waydroid-apk / 50-desktop-theme / 60-envvars / 70-docs / 80-drivers / 85-printing），`qianyu module list|status|apply`。
11. 系统介绍与教程可被 Agent 读取：`/etc/qianyu/AGENTS.md`、`/etc/qianyu/manifest.json`、`/usr/share/qianyu/docs/{SYSTEM,TUTORIAL,MODULES,AGENT-GUIDE}.md` + `manual.html`（含 1.1 修复记录）。
12. 支持设置环境变量：`qianyu env set/list/unset/shell`，写入 `~/.config/environment.d/qianyu.conf` 或 `/etc/environment.d/90-qianyu.conf`。
13. 内置全部驱动/固件：41 个驱动/固件/工具包——`linux-firmware`、`firmware-sof-signed`、Intel/AMD 微码、`bluez`+`bluedevil`、`network-manager`/`wpasupplicant`/`wireless-regdb`/`iw`/`rfkill`、`modemmanager`、`usb-modeswitch`、`libinput`+`xserver-xorg-input-all/wacom`、`iio-sensor-proxy`、`power-profiles-daemon`、`exfatprogs`/`ntfs-3g`、`udisks2`、`fprintd`、`dkms`+`linux-headers-generic`、`xserver-xorg-video-all`；打印扫描：`cups`+`cups-filters`+`printer-driver-all`/`gutenprint`/`postscript-hp`/`hplip`+`print-manager`+`system-config-printer`+`sane-utils`/`sane-airscan`+`avahi-daemon`。
14. 桌面默认仅 4 个图标：回收站、文件管理器、终端、Firefox 浏览器（`/etc/skel/桌面/`，图标为 1.1 新马卡龙图标）。
15. 已删除自带游戏（kmahjongg/kmines/kpat/ksudoku 及依赖库）。
16. 所有可见/可点击界面中文；时区默认亚洲·上海；公司信息写入 `os-release/lsb-release/issue/motd/qianyu.conf/about/Plymouth/Calamares/登录欢迎气泡/手册/Firefox 书签`。
17. 不向外部服务器发送数据：卸载 `plasma-welcome`/`kdeconnect`/`apport`/`whoopsie`/`geoclue-2.0`；禁用 motd-news/fwupd-refresh；Firefox 遥测/研究/崩溃上报/Pocket/安全浏览远程查询/条款弹窗/欢迎页全部关闭（autoconfig lockPref + policies）。

---

## 三、常用操作

- 打开终端：桌面双击「终端」，或 `Super` 键 → 输入 `konsole` → 回车
- 系统自检：`qianyu doctor`；系统信息：`qianyu info` / `qianyu version`
- 阅读手册：桌面 Firefox 打开 `/usr/share/qianyu/docs/manual.html`，或 `qianyu docs`；Agent 读 `/etc/qianyu/AGENTS.md`
- 模块管理：`qianyu module list` / `qianyu module status 80-drivers`
- 输入法：`Ctrl+空格` 中英切换；`qianyu im set rime|pinyin|ibus-rime|ibus-pinyin|none`
- 运行 exe：`qianyu exe 你的程序.exe`；安卓：`qianyu apk status` → `qianyu apk install xxx.apk`；deb：`sudo apt install ./xxx.deb`
- 密码策略：`qianyu password-policy status|open|strict`；环境变量：`qianyu env set KEY VALUE`
- 打印机：系统设置 → 打印机（CUPS，`http://localhost:631`）；扫描：`sane-airscan` / Skanlite

**安装到硬盘**：启动 Live → `Super` → 输入 `calam` → 回车 → 中文向导：欢迎 → 位置（默认 亚洲/上海）→ 键盘（Chinese）→ 分区（选「抹除磁盘」）→ 用户（填用户名与密码，默认勾选不询问密码自动登录）→ 摘要 → 安装 → 「安装成功！」→ 重启。

---

## 四、构建与二次开发

构建在 WSL2 (Debian) 中完成，构建根 `/root/qianyu-build/`（保留 `rootfs`、`iso_tree`、`base.iso`）：

```bash
bash scripts/build-in-wsl.sh repack   # 重新打 squashfs（约 5 分钟）
bash scripts/build-in-wsl.sh mkiso    # 生成 ISO（约 1 分钟，含 -iso-level 3）
```
注意：绝不可运行 `all/overlay/chroot/unsquash`（会回滚定制）；`scripts/` 下 `r3-fixes.sh` … `r11-fixes.sh` 为本轮各次 rootfs/overlay 修改脚本，可作为后续改包参考。

---

## 五、验证记录（最终 1.1 ISO，VirtualBox 实测）

- 启动画面：qianyu 1.1 LTS + 蒙阴乾羽网络科技有限公司 · qy69.cn + 正在启动 + 三点动画（粉色 Plymouth）— `106-plymouth.png`
- Live 首次开机：自动登录免密、全中文桌面、马卡龙粉紫壁纸、4 个新图标（回收站/文件管理器/终端/Firefox 浏览器）、底部粉色任务栏、北京时间、中文欢迎气泡（含公司/邮箱/官网/无需密码提示），无 Discover 更新弹窗 — `100-live-desktop.png`
- KRunner（Super 搜索）：粉色主题、中文条目 — `107-krunner.png`
- Firefox：首启为新标签页搜索主页（中文、百度、搜索主页），无条款弹窗、无欢迎页；粉色标题栏 + 右上角最小化/最大化/关闭按钮肉眼清晰可见；访问 `https://qy69.cn` 加载成功（联网/DNS 正常）— `101-firefox-newtab.png`、`102-firefox-web.png`
- 系统手册：Firefox 打开 `file:///usr/share/qianyu/docs/manual.html`，粉色主题、左侧中文目录、正文全中文无乱码、标签页与导航栏中文 — `103-manual.png`
- Konsole：中文菜单栏、奶油粉配色、粉色标题栏 — `104-konsole.png`
- 中文输入法：`Ctrl+空格` 切换英文/中文正常，中文模式出现 Rime 拼音候选窗（过程截图已清理，日志记录于本轮）
- 安装器：Calamares 简体中文欢迎页正常加载进入主界面（修复 internet 检查卡住后）— `105-cala-welcome.png`
- 命令行自检（本轮 chroot 校验 + Live 终端）：`qianyu version/info`、`qianyu module status`、`qianyu apk status`（Waydroid 离线镜像已初始化并就绪）、`waydroid status`（Session/Container RUNNING，`sys.boot_completed=1`）、着色方案 `qianyu` 应用成功、Firefox/NSS 配置 JSON 校验通过

**本轮未能完成的验证（如实说明）**
- 在本 VM 上自动化点完 Calamares 全程（分区/用户/安装/重启）未成功：VirtualBox headless 无鼠标注入，键盘自动化在 Qt 表单调焦上不可靠；GUI 模式下主机鼠标控制首次尝试命中窗口偏差。安装器各页面已逐个确认可正常显示与中文，欢迎页可正常加载；**建议你在 GUI 窗口用鼠标完成一次安装（约 8–10 分钟）做最终确认**。
- 安装后系统的「恢复上次火狐会话」、Waydroid 图形界面在实机安装后的表现、Konsole/全部应用窗口配色，待你安装后实测（见下）。

---

## 六、已知边界

- **Firefox「恢复上次会话」**：已用 autoconfig 锁定 `browser.startup.page=3` 并移除冲突的策略项；由于安装流程未在本轮自动化跑完，请在安装后实测：开两个标签页 → 关闭 Firefox → 重开，应恢复上次标签页；若无会话则显示新标签页（搜索主页）。
- **Waydroid 图形界面黑屏（VirtualBox 环境）**：Live 下容器已正常启动（`sys.boot_completed=1`），但 Android 图形合成器（`android.hardware.graphics.composer@2.1` / SurfaceFlinger）在 VirtualBox 虚拟显卡下无法启动，导致 `waydroid show-full-ui` 黑屏；容器 `/dev/dri` 只有 `renderD128` 无 `card0`、live 的 overlayfs 也限制了 waydroid overlay 挂载。倾向为 VirtualBox 图形栈限制，实体机/装到硬盘后的表现待确认；`qianyu apk install xxx.apk` 与容器命令行链路正常。
- **TTY 纯文本控制台**字体不含汉字，`Ctrl+Alt+F2` 字符终端中文显示为方框（图形桌面正常）。
- **安装器个别上游英文**：Calamares 摘要页分区一栏个别字符串来自上游未汉化；安装后 GRUB 子条目「Advanced options…」「Memory test…」为 GRUB 上游英文（Live 菜单已全中文）。
- **Rime 首次启动**会弹 1~2 条英文状态气泡（Rime is ready），几秒消失，不影响中文输入。
- **NVIDIA 独显**闭源驱动未预装（nouveau 与 `xserver-xorg-video-all` 已内置），需要时 `sudo ubuntu-drivers install`。
- **Wine** 仅面向轻量 exe；大型游戏/反作弊不保证。

---

## 七、镜像校验

- 文件：`qianyu-1.1-amd64.iso`（构建时间 2026-12-28 11:06:03）
- 大小：5,729,644,544 字节（约 5.34 GiB / 5.73 GB）
- SHA256：`B408A16939D19B9D8909EE3444D5A43D9035DD3CCF651E5DC9A5E0C50574E93C`

校验命令（Windows PowerShell）：`Get-FileHash .\qianyu-1.1-amd64.iso -Algorithm SHA256`
---

## 追加修订（2026-12-28 12:12，R12–R14）
- **删除「用户反馈」**：移除 KDE 系统设置中的「用户反馈」模块（kcm_feedback 桌面项、插件、配置包），系统设置里不再出现。
- **「关于此系统」重做**：替换为 qianyu 自研页面（马卡龙粉紫卡片风格），展示：qianyu 1.1 LTS、蒙阴乾羽网络科技有限公司、qy@qycn.cc、https://qy69.cn、开源仓库（GitHub/Gitee）、Ubuntu 24.04 LTS + KDE Plasma 5.27、内核版本、架构、预装组件、隐私说明；提供「访问官网 / 发送邮件 / 打开系统手册 / 复制系统信息」按钮。
- **APK 双击安装 + 右键管理**：双击 .apk → 终端显示安装进度 → 安装到 Waydroid 并自动在桌面创建快捷方式；右键快捷方式（及 Dolphin 右键「乾羽应用管理」子菜单）→ 打开应用 / 卸载应用（带确认）/ 权限管理（kdialog 勾选存储、相机、麦克风、位置、联系人、电话、短信、日历、通知、蓝牙等权限，pm grant/revoke 生效）。
- **EXE 双击快速安装 + 右键卸载**：双击 .exe → 独立 WINEPREFIX 安装 → 自动识别开始菜单/桌面快捷方式或 Program Files 主程序 → 生成桌面快捷方式；右键 → 打开应用 / 卸载应用（优先运行自带 uninstall 程序，再清理 Wine 环境与快捷方式）/ 打开安装目录。
- **界面清晰度**：系统字体 10pt → 11pt，最小可读字体 8pt → 9pt，开启 Xft 抗锯齿 + hintslight 微调渲染，GTK 字体同步 11pt。
- **Rust 与性能**：本环境未能安装 Rust 工具链（apt 源拉取超时），本轮未交付 Rust 组件；内核 / KDE Plasma 未作重写（重写会破坏驱动兼容与现有应用生态）。
- 新镜像：qianyu-1.1-amd64.iso，5,729,746,944 字节，SHA256 1B69E02655ECDAAF6486D5D3E7BA671126A88375BFA4D8A38E25AB0790FA79B3。
- 开源地址：https://github.com/Wqy0514-3/qianyu-iso · https://gitee.com/qywangluokeji/qianyu-iso
