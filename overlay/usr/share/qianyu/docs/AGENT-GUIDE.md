# qianyu Agent 读取指南

本文件说明自动化 Agent（或 AI 助手）如何在 qianyu 系统内读取系统介绍、获取能力清单并执行常见任务。所有信息为纯文本 / JSON，便于程序化读取。

## 读取顺序（推荐）

1. `/etc/qianyu/manifest.json` —— 机器可读系统清单（版本、厂商、模块、命令、能力、校验方式）
2. `/etc/qianyu/AGENTS.md` —— 本文件（入口指引）
3. `/usr/share/qianyu/docs/SYSTEM.md` —— 系统介绍
4. `/usr/share/qianyu/docs/TUTORIAL.md` —— 使用教程
5. `/usr/share/qianyu/docs/MODULES.md` —— 模块化结构

命令行等效方式：

```bash
qianyu info          # 摘要信息
qianyu docs          # 列出文档
qianyu docs SYSTEM   # 阅读系统介绍
qianyu doctor        # 自检，输出各项能力是否可用
cat /etc/qianyu/manifest.json
```

## 关键路径

| 用途 | 路径 |
| --- | --- |
| 系统清单(JSON) | /etc/qianyu/manifest.json |
| Agent 入口 | /etc/qianyu/AGENTS.md |
| 系统介绍 | /usr/share/qianyu/docs/SYSTEM.md |
| 中文图文手册(网页) | /usr/share/qianyu/docs/manual.html |
| 使用教程 | /usr/share/qianyu/docs/TUTORIAL.md |
| 模块说明 | /usr/share/qianyu/docs/MODULES.md |
| 模块脚本 | /etc/qianyu/modules/*.sh |
| 主配置 | /etc/qianyu/qianyu.conf |
| 主题模板 | /etc/qianyu/templates/ |
| 管理命令 | /usr/bin/qianyu |

## 常见任务速查

| 任务 | 命令 / 路径 |
| --- | --- |
| 查看系统版本 | `cat /etc/os-release` 或 `qianyu info` |
| 查看公司信息 | `cat /etc/qianyu/manifest.json` → vendor 字段 |
| 安装软件(deb) | `sudo apt install ./x.deb` |
| 运行 exe | `qianyu exe app.exe` |
| 运行 apk | 镜像已内置、首次开机自动初始化；`qianyu apk status` / `qianyu apk install app.apk` / `qianyu apk launch` |
| 查看硬件/驱动状态 | `qianyu module status 80-drivers` |
| 查看打印机/扫描仪 | `qianyu module status 85-printing`；添加打印机 `lpadmin -p 名称 -E -v ipp://地址 -m everywhere` |
| 查看 WiFi/蓝牙 | `nmcli device status`、`bluetoothctl show` |
| 查看界面主题 | 主题包 `/usr/share/plasma/look-and-feel/org.qianyu.win11`，配色 `/usr/share/color-schemes/qianyu.colors`，Plymouth `/usr/share/plymouth/themes/qianyu/` |
| 排查火狐无法联网 | `resolvectl status`；`cat /etc/resolv.conf`（应为指向 ../run/systemd/resolve/stub-resolv.conf 的链接）；`ls /etc/systemd/resolved.conf.d/` |
| 切换输入法 | `qianyu im set rime|pinyin|ibus-rime|ibus-pinyin` |
| 设置环境变量 | `qianyu env set KEY VALUE` |
| 关闭/开启强制密码 | `sudo qianyu password-policy strict|open` |
| 系统自检 | `qianyu doctor` |
| 列出模块 | `qianyu module list` |
| 扩展模块 | 在 /etc/qianyu/modules/ 添加 XX-名称.sh（含 DESCRIPTION 注释与 apply/status） |

## 约束与事实

- 基础发行版：Ubuntu 24.04 LTS (noble)；包管理：apt/dpkg（deb）。
- 桌面：KDE Plasma 5.27，默认会话 Plasma (X11)，主题包 org.qianyu.win11（现代可爱简约），界面语言 zh_CN.UTF-8（locale-archive 已内置 zh_CN.UTF-8）。
- 网络：NetworkManager + systemd-resolved，`/etc/resolv.conf` → `../run/systemd/resolve/stub-resolv.conf`；兜底 DNS 223.5.5.5 / 119.29.29.29。
- 中文输入法：Fcitx5 + Rime（luna_pinyin_simp），Ctrl+空格 切换；Waydroid 安卓镜像已内置，通过嵌套 weston 在 X11 窗口中显示。
- 密码策略默认 open：sudo/polkit 免密、SDDM 自动登录；用户可通过 `qianyu password-policy` 自主切换。
- 所有系统级修改应放在 `/etc/qianyu/` 或对应模块中，保持模块化，不要直接破坏 `qianyu` 主程序逻辑。
- 公司：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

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
