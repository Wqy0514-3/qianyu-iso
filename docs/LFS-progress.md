# qianyu LFS 构建进度

## 阶段 0：准备（已完成 ✅ 2026-12-28）
- 工作区：`/root/qianyu-lfs/{sources,patch,logs,build,tools,bin}`；日志：`/root/qianyu-lfs/logs/s0-setup.log`
- 构建机环境：WSL2 Debian trixie，6 核，WSL 内存 7.4 GB（宿主 15.4 GB）
- **apt 之前失败的根因已定位**：默认源走 IPv6（`Network is unreachable`）→ 已改用 USTC 镜像源 + 强制 IPv4，`apt update/install` 恢复正常
- 宿主依赖已装：`gawk m4 bison texinfo python3 flex g++ gperf curl git xz-utils bzip2`
- **Rust 工具链已可用**：`rustc 1.85.1` / `cargo 1.85.1`（阶段 5 的 Rust 小工具可真正编译进系统）
- **源码已全部下齐并校验通过**（`logs/s0-verify.log`）：
  - LFS 12.2 清单 93 项：87 个 tar 包 `tar -t` 全部可读，6 个补丁均有 `@@` hunk，0 损坏、0 缺失；共 518 MB
  - 内核 `linux-6.8.12.tar.xz`：142,594,556 字节，`tar -tJf` 通过（`linux-6.10.5.tar.xz` 已删，不用）
- **网络加速方案（橘子加速器）**：
  - 加速器连接后为 **sing-box TUN 模式**（虚拟网卡 `utun12`，路由接管 Windows 默认出口）；其本地 SOCKS5 在 `127.0.0.1:1086`（账号 `pidun`）
  - WSL 保持 **NAT 模式**即可借道（Windows 把 WSL 的出站流量一起送进 TUN）；曾试过 `.wslconfig` mirrored 模式，WSL 可直连 `127.0.0.1:1086` 但直连 TLS 反而全断，已回退删除 `.wslconfig`
  - 实测：Windows 侧 curl 经加速器下 USTC 约 2.3 MB/s；WSL 经加速器单连接访问 cdn.kernel.org 约 0.5 MB/s（QoS 限单连接），**8 路分片聚合约 2–4 MB/s**
  - 因而内核用 `scripts/lfs-kernel-parallel.sh`（16 MB 分片 × 8 路 curl `-r` + 合并 + `tar -tJf` 校验）1 分钟下完；大包（e2fsprogs、groff）同样分片补齐
  - 注意：加速器节点偶发抖动（个别域名超时/重置），失败重试或换镜像（ftp.gnu.org / mirrors.kernel.org / GitHub releases）即可；expat 最终经 Windows 侧 curl 下载后拷入 WSL
- 阶段 0 产出脚本：`scripts/lfs-s0-dl3.sh`（补齐下载）、`lfs-s0-dl4.sh`（补 expat/libxcrypt）、`lfs-expat.sh`、`lfs-groff.sh`、`lfs-s0-fix-bad.sh`（修截断包）、`lfs-kernel-parallel.sh`、`lfs-s0-verify.sh`（终检）、`lfs-nat-speed.sh`/`lfs-mirror-speed.sh`/`lfs-kernel-mirrors.sh`/`lfs-multistream.sh`（测速）

## 阶段 1：交叉工具链（第 5 章，已完成 ✅ 2026-12-28 14:49–15:08）
脚本 `scripts/lfs-s1-toolchain.sh`（标记 `$LFS/.stage1/*.done`，可断点续跑）；全部日志在 `/root/qianyu-lfs/logs/s1-*.log`：
- binutils-2.43.1（pass1，装到 `$LFS/tools`）✅ 69 秒
- gcc-14.2.0（pass1，C/C++，依赖内置 mpfr/gmp/mpc）✅ 11 分钟
- Linux **6.8.12** API 头文件（`make headers` 装到 `$LFS/usr/include`，141 个头文件目录）✅ 19 秒
- glibc-2.40（+ `glibc-2.40-fhs-1.patch`，`--enable-kernel=4.19 --disable-nscd`，动态链接器 `$LFS/lib64/ld-linux-x86-64.so.2`，解释器自检通过）✅
- libstdc++（gcc 源码树）✅
- 验收：`x86_64-lfs-linux-gnu-gcc (GCC) 14.2.0` 可用；`$LFS/tools` 1.5G、`$LFS/usr` 131M

## 阶段 2：第 6 章临时工具（已完成 ✅ 15:09–15:37）
脚本 `scripts/lfs-s2-ch6.sh`（标记 `$LFS/.stage2/*.done`，17 步全过）：
- m4、ncurses（含 tic/termcap 兼容处理）、bash（`/bin/sh→bash`）、coreutils、diffutils、file、findutils、gawk、grep、gzip、make、patch、sed、tar、xz
- binutils-2.43.1（pass2，装到 `$LFS/usr`）✅ 1 分 40 秒
- gcc-14.2.0（pass2，完整 C/C++，`$LFS/usr/bin/cc→gcc`）✅ 17 分 40 秒

## 阶段 3：第 7 章 chroot 基础系统（已完成 ✅ 15:40–15:50）
脚本 `scripts/lfs-s3-ch7.sh`（宿主侧：建目录树、挂载 dev/proc/sys/devpts/run/dev/shm、绑定 `/sources`）+ `lfs-s3-ch7-inner.sh`（chroot 内执行）：
- `/etc/{passwd,group,hosts,mtab}`、`C.UTF-8` locale、/var/log 初始文件
- gettext 0.22.5（msgfmt/msgmerge/xgettext）、bison 3.8.2、perl 5.40.0、Python 3.12.5（`--enable-shared --without-ensurepip`）、texinfo 7.1、util-linux 2.40.2
- 清理：删除 `/tools`、`/build`、`.la`、文档目录；chroot 卸载干净（挂载点 0）
- 当前 `$LFS` 共 2.1G，`/usr/bin` 360 个程序；`/root/qianyu-lfs/build` 9.1G（中间产物，后续可清理）

## 阶段 4：第 8 章最终系统（已完成 ✅ 16:07–17:56，80+1 步全过）
通用执行器 `scripts/lfs-s4-chroot-run.sh <inner> <tag>`：挂载虚拟文件系统 + `/sources` → chroot 运行 → 回收日志/标记 → 卸载。所有步骤在 chroot 内以 `/tmp/ch8-<name>.done` 断点续跑，构建目录 `/build/<pkg>` 每步重建。四批 + 一个补漏：
- **批次 A `lfs-s4-ch8a-inner.sh`**（17 步，16:29 完成）：man-pages、iana-etc、glibc 终版（`--enable-stack-protector=strong --disable-nscd`，生成 zh_CN.UTF-8 / zh_TW / zh_HK / en_US 等 locale，Asia/Shanghai 时区，tzdata 2024a）、zlib、bzip2、xz、lz4、zstd、file、readline、m4、bc、flex、tcl、expect、dejagnu
- **批次 B `lfs-s4-ch8b-inner.sh`**（22 步，17:09 完成）：pkgconf、binutils 终版、gmp、mpfr、mpc、attr、acl、libcap、libxcrypt、shadow、**gcc 14.2.0 终版（19 分钟）**、ncurses 终版、sed、psmisc、gettext、bison、grep、bash、libtool、gdbm、gperf、expat
- **批次 C `lfs-s4-ch8c-inner.sh`**（27 步，17:38 完成）：inetutils（ifconfig 移至 /usr/sbin）、less、perl 终版、XML::Parser、intltool、autoconf、automake、**openssl 3.3.1**、libelf、libffi、**Python 3.12.5 终版（PGO）**、flit-core、wheel、setuptools、ninja、meson、coreutils 终版、check、diffutils、gawk、findutils、groff、**grub 2.12（BIOS 平台）**、gzip、iproute2、kbd、libpipeline（源码包为 `.tar.gz`，已修正）
- **批次 D `lfs-s4-ch8d-inner.sh`**（14 步，17:49 完成）：make、patch、tar、texinfo、vim 9.1、MarkupSafe、Jinja2、systemd 256.4、dbus、man-db、procps-ng、util-linux 终版、e2fsprogs、cleanup（删除 .la / 交叉前缀 / /build）
- **补漏 `lfs-s4-kmod-inner.sh`**：第 8 章 8.49 `kmod-33` 之前漏排，补编并建立 `/usr/sbin/{modprobe,insmod,rmmod,modinfo,depmod}` 符号链接；随后**重编 systemd**（`systemctl --version` 已带 `+KMOD`、`+LIBFDISK`）
- 验收：`$LFS` 约 3.1 GB、`/usr/bin` 685 个程序；`systemd 256 (256.4)`、`gcc 14.2.0`、`python3.12`、`openssl`、`grub-mkimage`、`kmod`、`vim` 就位

## 阶段 4 收尾：第 9 章 systemd 基础配置 + 第 10 章内核 + 首次可启动镜像（已完成 ✅ 18:00–19:05）
- `scripts/lfs-s4-ch9-inner.sh`（17:57 执行 ✅）：默认 DHCP 网络（`/etc/systemd/network/10-qianyu-dhcp.network`，启用 networkd/resolved；关闭 timesyncd 不对外发数据）、hostname `qianyu`、`/etc/hosts`、`Asia/Shanghai` + UTC 硬件时钟、`zh_CN.UTF-8` 默认中文、`/etc/profile`（加载 `/etc/qianyu/env.d/*.sh` 与 `~/.qianyu/env.sh` 环境变量）、inputrc、shells、tmpfiles.d、coredump MaxUse=5G、USB 模块顺序；`/etc/os-release`、`/etc/lsb-release`、`/etc/issue`、`/etc/motd`、`/etc/qianyu-release` 全部写入 qianyu OS 1.0.0 + 蒙阴乾羽网络科技有限公司（不出现 Ubuntu/LFS）
- `scripts/lfs-s4-k10-inner.sh`（18:00–18:22 ✅）：内核 **6.8.12-qianyu**（`CONFIG_LOCALVERSION="-qianyu"`），x86_64 defconfig 为底 + 我们追加：ext4/vfat/iso9660/squashfs/overlay/erofs/fuse 内置，AHCI/NVMe/VirtIO 块设备内置，virtio-gpu/bochs/vboxvideo/i915/amdgpu/nouveau，virtio-net/e1000/r8169，WiFi（iwlwifi/rtw88/rtw89/mt76/ath/rtl8xxxu/brcmfmac/mwifiex），蓝牙（btusb/hciuart），触摸板（hid-multitouch/i2c-hid），USB（xHCI/EHCI/存储/打印机/摄像头/声卡/串口），声卡（HDA 全套+USB），打印（USB_PRINTER、PARPORT+PRINTER），cgroups/namespaces/seccomp/PSI 与 **Android Binder（binder,hwbinder,vndbinder）+ binderfs**（Waydroid 用）。产出 `/boot/vmlinuz-6.8.12-qianyu`（10.6 MB）、`/boot/config-6.8.12-qianyu`、`/boot/System.map-6.8.12-qianyu`、`/usr/lib/modules/6.8.12-qianyu`（89 MB，depmod 完成）
- `scripts/lfs-s4-k10b-inner.sh`（18:30–18:54 ✅）：关闭 `X86_VERBOSE_BOOTUP/EARLY_PRINTK` 重编，开机不再刷内核解压日志，只显示 qianyu
- `scripts/lfs-autologin.sh`：root 无密码（shadow 留空）、`getty@tty1` 自动登录（`--autologin root --noclear`）、`/root/.bash_profile` 欢迎横幅（VGA 文本模式无汉字字体时用简洁 ASCII 横幅，fbcon+中文字体就绪后自动显示中文）
- `system-files/`（已同步进 `$LFS`）：`/usr/bin/qianyu` 工具箱（version/status/doctor/env/module/pkg/apk/exe）、`qianyu-help`、`qianyu-status`、`/usr/share/qianyu/docs/01-系统介绍.md`、`02-使用教程.md`、`03-Agent开发指南.md`、`/etc/qianyu/modules/`（README + 9 个规划模块占位 meta）
- `scripts/lfs-image-build.sh`：生成可启动磁盘镜像 `/root/qianyu-lfs/images/qianyu-1.0.0.raw`（16G 稀疏，实占 3.3G；MBR + ext4 单分区 + GRUB 2.12 BIOS，`grub.cfg` 仅一个菜单项 `qianyu OS 1.0.0`，root=/dev/sda1）；经 `VBoxManage convertfromraw` 转为 `vm/qianyu/qianyu-disk.vdi` 并挂到已有 VirtualBox 虚拟机 `qianyu`（SATA0、6144MB 内存、VMSVGA），启动验证 ✅：无内核刷屏 → 自动登录 → 欢迎横幅 → 提示符 `root@qianyu:~#`，`systemctl is-system-running` = running，`uname -r` = `6.8.12-qianyu`

## 下一步（阶段 5：桌面与生态，跨多轮）
1. 桌面环境与窗口（现代简约 + 微可爱，浅色默认/深色可切换，全中文，默认桌面图标仅 回收站/浏览器/文件管理器/终端，无游戏）
2. Firefox 火狐（中文搜索主页 + 恢复上次会话）、开源中文输入法、文件管理器、终端、回收站
3. Waydroid（安卓 APK 双击安装 + 桌面快捷方式右键 打开/卸载/权限）、Wine（EXE 双击安装 + 卸载）、DEB 双击安装
4. Rust 自研工具（qianyu 工具箱、预读加速守护、关闭索引器等）、开源软件致谢页
5. 中文字体 + fbcon 中文控制台；linux-firmware 固件
6. 阶段 6：ISO 输出（版本号 1.0.0）+ 虚拟机全流程验证 + 开源同步

## 关键风险
- ~~USTC 下载速度偏慢~~ 已由橘子加速器 TUN + 分片并行解决（大文件用 `curl -r` 8 路分片）
- 加速器节点偶发抖动，下载失败需重试；编译阶段不依赖外网，仅阶段 3/4 拉取部分源码时需要
- 阶段 4（Qt + KDE 全栈）耗时最长，跨多轮会话## 阶段 5：桌面与生态（进行中，2026-12-28 20:00 起）

### 批次 T1：图形/字体/输入/Wayland 基础库（已完成 ✅，16+1 包）
`scripts/lfs-s5-t1-inner.sh`：libpng 1.6.44、freetype 2.13.3、harfbuzz 9.0.0、fontconfig 2.15.0、pixman 0.43.4、libdrm 2.4.124、libxml2 2.13.3、libxkbcommon 1.7.0、xkeyboard-config 2.42、libevdev 1.13.6、libdisplay-info 0.2.0、wayland 1.23.1、wayland-protocols 1.36、seatd 0.8.0（libseat-logind=systemd）、mtdev 1.1.7、libinput 1.28.1（第一次失败因缺 mtdev，已补）。
源码全部来自 `deb.debian.org/debian/pool/main/<x>/<源码包>/` 的 `orig.tar.*`（WSL 下 USTC 不通、freedesktop 系域名不稳，只有 deb.debian.org 稳定可重试）。

### 批次 T2：软件渲染与合成器（已完成 ✅）
`scripts/lfs-s5-t2-inner.sh`（可断点续跑，标记 `/tmp/ch8-s5-*.done`）：
- mako 1.3.10、PyYAML 6.0.3（mesa 需要）→ pip3 本地安装
- wayland-protocols 1.44（覆盖 T1 的 1.36，mesa 25 要求 ≥1.41）
- **mesa 25.2.6**（`-Dgallium-drivers=softpipe -Dllvm=disabled -Dplatforms=wayland -Degl=enabled -Dgles2=enabled -Dgbm=enabled -Dglx=disabled -Dvulkan-drivers=`）：产出 `libEGL.so.1`、`libGLESv2.so.2`、`libgbm.so.1`、`libgallium-25.2.6.so`（未装 llvm；25.x 已无 `swrast` 选项，软件光栅用 `softpipe`）
- hwdata 0.413（`./configure && make install`，提供 hwdata.pc + pnp.ids，wlroots drm 后端需要）
- **wlroots 0.18.2**（`-Drenderers=gles2 -Dbackends=drm,libinput -Dsession=enabled -Dxwayland=disabled -Dcolor-management=disabled -Dlibliftoff=disabled`）→ `libwlroots-0.18.so`
- 踩坑：mesa 失败点依次是 `swrast` 选项名、缺 PyYAML、wayland-protocols <1.41；wlroots `renderers` 只有 auto/gles2/vulkan（无 pixman）且需要 hwdata 的 pkg-config；这些已在脚本内修正
- 注意事项：`lfs-s5-t2-inner.sh` 末尾有 `rm -rf /build/s5`（T2 成功后构建目录会清空）

### 中文字体 + 彩色表情（已完成 ✅）
`scripts/lfs-s5-dl-fonts-deb.sh`（从 Debian fonts-noto-cjk / fonts-noto-color-emoji 的 deb 中提取，因 github raw 下载不稳定）：NotoSansCJK-Regular.ttc（19.5MB）、NotoSansCJKsc-Bold.otf（17.0MB）、NotoSansCJKsc-Medium.otf（16.5MB）、NotoColorEmoji.ttf（11.1MB）。
`scripts/lfs-s5-fonts-inner.sh`：装到 `/usr/share/fonts/noto-cjk` 与 `/usr/share/fonts/noto-emoji`，写 `/etc/fonts/local.conf`（sans-serif/serif/monospace 首选 Noto Sans CJK SC、emoji 首选 Noto Color Emoji），`fc-cache -f`。验收（`lfs-s5-verify-inner.sh`）：`fc-list :lang=zh` 列出 Noto Sans CJK SC/TC/HK/JP/KR 与 Mono；`fc-match sans-serif` → Noto Sans CJK SC Regular，`fc-match monospace` → Noto Sans Mono CJK SC，`fc-match emoji` → Noto Color Emoji。

### 批次 T3：合成器与绘图栈（已完成 ✅）
`scripts/lfs-s5-t3-inner.sh`：
- pcre2 10.49（glib 依赖）→ glib 2.90.3（gio/glib/gobject/gio-standalone，`-Dtests=false -Dintrospection=disabled -Dlibmount=enabled -Dnls=enabled`）→ fribidi 1.0.16 → cairo 1.18.6（wayland 无 xlib/xcb，freetype/fontconfig/png/zlib/glib 开）→ harfbuzz 12.3.2（覆盖 T1 的 9.0.0，pango 1.58 要求 ≥11）→ meson 1.13.0（覆盖系统 1.5.1，fontconfig 2.17 要求 ≥1.6.1）→ fontconfig 2.17.1（覆盖 T1 的 2.15.0，pango 要求 ≥2.17）→ pango 1.58.3 → libsfdo 0.1.4 → **labwc 0.8.3**（wlroots 0.18 系；pool 里最新 0.20.3 要 wlroots 0.19 故固定 0.8.3；`-Dxwayland=disabled -Dsvg=disabled -Dman-pages=disabled`）→ `/usr/bin/labwc`
- 踩坑：pango 1.58 要 harfbuzz≥11、fontconfig≥2.17；fontconfig 2.17 要 meson≥1.6.1；labwc 0.8.3 要 libsfdo-basedir

### 阶段 5 后续（未开始）
1. 会话启动：dbus + systemd-logind 会话 + 自动登录后启动 labwc（`WLR_RENDERER=gles2` / `WLR_BACKENDS=drm,libinput`），VirtualBox 下走 vmwgfx（VMSVGA）或 virtio-gpu
2. 自研桌面壳（面板/开始菜单/桌面图标/壁纸/右键菜单/设置/文件管理器/终端/回收站/浏览器入口/加速器快捷方式），现代可爱简约风格，浅色默认+深色可切换，全中文，版本 1.0.0
3. Firefox、开源中文输入法（fcitx5 或 ibus+rime）、Waydroid（内核 binder 已就绪）、Wine、DEB/APK/EXE 双击安装、桌面右键
4. Rust 重构自研工具（qianyu CLI、预读加速、关闭索引器）、开源软件致谢页、linux-firmware 固件
5. 重新生成镜像 / 最终 ISO + 虚拟机验证 + 开源同步

### 阶段 5 续（2026-12-28 23:35 – 2026-12-29 01:05）：桌面会话首次在虚拟机跑起来 ✅

1. **seatd / libseat 重建**：`lfs-s5-t1-inner.sh` 的 seatd 步骤改为 `-Dserver=enabled -Dlibseat-builtin=enabled -Dlibseat-seatd=enabled -Dlibseat-logind=systemd`（系统 systemd 以 `-PAM` 构建，没有 logind 会话，因此桌面会话用 `LIBSEAT_BACKEND=builtin` 直接接管 DRM）。产出 `/usr/bin/seatd` 与含 builtin 后端的 `libseat.so.1`。
2. **桌面会话启动链路（新增 system-files）**：
   - `/usr/bin/qianyu-session`：设置中文 locale、`XDG_RUNTIME_DIR=/run/user/0`、`XDG_SESSION_TYPE=wayland`、`XDG_CURRENT_DESKTOP=qianyu`、`LIBSEAT_BACKEND=builtin`、`WLR_BACKENDS=drm,libinput`、`WLR_RENDERER=gles2`、XKB 布局、`MOZ_ENABLE_WAYLAND=1` 等；加载 `/etc/qianyu/env.d/*.sh` 与 `~/.qianyu/env.sh`；日志写 `/var/log/qianyu/session.log`；`exec /usr/bin/labwc`
   - `/root/.bash_profile`（`lfs-autologin.sh` 生成）：tty1 自动登录后，若存在 `/dev/dri/card0` 且未设 `QIANYU_SAFE_CONSOLE`，自动调用 `qianyu-session`；退出桌面回到控制台（可再输 `qianyu-session`）
   - `/etc/xdg/labwc/rc.xml`：现代可爱简约默认配置（gap 8、cornerRadius 12、思源黑体、`icon:iconify,max,close` 窗口按钮、中文工作区名 主桌面/工作区、Root 右键菜单、标题栏拖动/双击最大化、W/Super 快捷键）；**注意 labwc 0.8 的 `windowSwitcher` 是顶层元素、鼠标上下文名是 `Title`/`Maximize`/`Iconify`/`Close`/`Client`（不是 `TitleBar Close` 之类）**
   - `/etc/xdg/labwc/menu.xml`：全中文桌面右键菜单（打开终端/文件管理器/浏览器/系统设置/系统使用手册/更改壁纸/重新加载桌面/重启桌面/退出到控制台/重启电脑/关机）
   - `/etc/xdg/labwc/autostart`：按“存在才启动”的方式拉起 fcitx5、qianyu-inputd、qianyu-wallpaper、qianyu-shell（后续模块就绪即自动生效）
   - `/usr/share/themes/qianyu/openbox-3/themerc`：莓粉 + 奶白 + 深葡萄灰 的浅色主题（圆角 12、菜单/标题栏/OSD 配色）
   - `lfs-sync-systemfiles.sh` 增加去 CRLF、可执行权限处理
3. **第一次 VM 启动图形会话失败及定位**：`session.log` 显示 `vmwgfx: driver missing` → mesa 25.2 的 `libgallium` 是单一 DRI 库，VirtualBox VMSVGA 的内核驱动名 `vmwgfx` 对应 mesa 的 `svga` Gallium 驱动，而 svga 与 llvmpipe 都需要 LLVM，首版 mesa 用 `-Dllvm=disabled` 只编了 softpipe，所以 EGL 无法初始化。
4. **批次 T4：cmake + LLVM 19 + 重建 mesa**（`scripts/lfs-s5-t4-inner.sh`）：
   - 源码经 `mirrors.tuna.tsinghua.edu.cn/debian/pool` 下载（本轮 deb.debian.org 再次失联，TUNA/USTC/阿里云等均可达）：`cmake_3.31.6.orig.tar.gz`、`llvm-toolchain-19_19.1.7.orig.tar.xz`（156MB，解压仅取 `llvm/` 子树）
   - cmake 3.31.6 bootstrap 安装（约 9 分钟）；LLVM 19.1.7 以 Ninja 构建（X86 目标、`LLVM_BUILD_LLVM_DYLIB=ON`、`LLVM_LINK_LLVM_DYLIB=ON`、`LLVM_PARALLEL_LINK_JOBS=1`，约 45 分钟）→ `/usr/lib/libLLVM.so.19.1`、`/usr/bin/llvm-config`、头文件
   - **mesa 重建**：`-Dgallium-drivers=llvmpipe,softpipe,svga -Dllvm=enabled -Dshared-llvm=enabled -Dcpp_rtti=false`（LLVM 未开 RTTI，mesa 必须 `-Dcpp_rtti=false`；首次因缺此参数 meson 报错）；`libgallium-25.2.6.so` 现在动态链接 `libLLVM.so.19.1`（21.5MB，含 `llvmpipe`、`softpipe`、`vmwgfx`），`meson configure` 显示 Drivers: llvmpipe softpipe svga
   - 坑：`step_mesa_llvm` 末尾的 `ls`/`grep` 曾把失败步骤误判为 DONE，已改为 meson/ninja/install 每步 `|| exit 1` 并用 `ldd` + `strings` 校验
5. **镜像 & 虚拟机验证**：`lfs-image-build.sh`（新增排除 `/build` 构建目录）；新镜像实占 6.4GB（清理 /build 后再打包会更小）；VirtualBox `qianyu` 启动后：**黑屏 + 可见鼠标指针**，即 labwc 的 DRM 输出与 EGL/GLES2 渲染已成功（背景黑是因为还没有壁纸/桌面壳进程）。已再修掉 rc.xml 中 labwc 报错的 `windowSwitcher` 位置与鼠标上下文名并同步进系统。

### 下一步
- 自研桌面壳（Rust，宿主机 rustc 1.85.1 可交叉编 glibc 程序）：壁纸 + 面板/开始菜单 + 桌面图标（回收站/浏览器/文件管理器/终端，其余不默认）+ 中文右键菜单 + 浅色/深色主题切换
- 终端模拟器、文件管理器、文本/图片查看、设置、应用安装器（DEB/APK/EXE）；Firefox（Wayland 原生）；fcitx5 + rime 中文输入法；Waydroid；Wine；linux-firmware
### 阶段 5 续（2026-12-29）：Rust 自研桌面壳 qianyu-desktop 在虚拟机真实显示 ✅

1. **自研桌面壳 desktop/qianyu-desktop（纯 Rust，零外部 crate 依赖，约 500KB）**：
   - 手写 Wayland 线协议（UnixStream socket 直接收发：wl_display/wl_registry/wl_callback/wl_compositor/wl_region/wl_surface/wl_shm/wl_shm_pool/wl_buffer/wl_seat/wl_pointer/xdg_wm_base/zwlr_layer_shell_v1）
   - 经 FFI 调用系统自带 cairo / pango / pangocairo / gobject / glib 绘制，字体 Noto Sans CJK SC
   - 3 套壁纸（莓粉晨光 / 薄荷晴空 / 暮光葡萄，~/.config/qianyu/wallpaper 切换，qianyu-wallpaper-next 循环），右下角公司水印「qianyu OS 1.0.0 · 蒙阴乾羽网络科技有限公司」
   - 桌面固定 4 图标：回收站 / 浏览器 / 文件管理器 / 终端（98×106 左列排布，input region 仅覆盖图标，其余穿透给 labwc 右键菜单）
   - 顶部悬浮面板（layer top，高 52、圆角胶囊）：乾 logo + 开始、3 快捷圆图标、居中「YYYY年M月D日 星期X · HH:MM」、「中文」胶囊、电源按钮
   - 开始菜单（layer overlay，336×510）：7 项（浏览器/文件管理器/终端/系统设置/使用手册/更改壁纸/回收站）+ 底部「重启电脑 / 关机」；电源按钮弹 200×136 电源菜单；全部中文，悬停高亮
   - --preview <dir> 可在 chroot 内离线渲染验收图；--version 输出版本
2. **构建方式**：scripts/build-desktop.sh（宿主机 rustc 1.85.1 + LFS 内 cairo/pango 库，-Wl,-rpath-link 解决 LFS libm 链接脚本问题；产物复制到 system-files/usr/bin/qianyu-desktop 与 $LFS/usr/bin/）；lfs-sync-systemfiles.sh 增加 ELF 判断，二进制只 chmod 755 不跑 sed
3. **labwc 配置清理**：rc.xml 删掉错误的 windowSwitcher 字段；themerc 删 	itlebar.height、补 menu.width.max: 280；menu.xml 移除无效 Restart 动作
4. **调试与根因（关键）**：
   - 首次 VM 启动报「Wayland 合成器缺少 wl_compositor / wl_shm / wlr-layer-shell 能力」→ 补发 wl_display.get_registry(new_id=2)（opcode 1）
   - 随后黑屏：日志 invalid arguments for wl_display#1.sync → 对照 libwayland wl_connection_demarshal 的 wl_map_reserve_new，确认**客户端对象 id 必须从 1 起连续分配，不能跳号**；原实现 next_id 从 4 开始跳过 3 导致服务端断开，改为从 3 起顺序分配后解决
   - 顺带修复 wl_shm_pool.create_buffer 漏写 
ew_id（应含 buffer_id 共 6 个 u32）
5. **虚拟机验收**：
   - 真实 VirtualBox 桌面成功显示（lfs-cache/vm-shot-s5-desktop7.png / m-shot-s5-desktop-final.png）：莓粉壁纸 + 4 个桌面图标 + 悬浮顶栏（开始/快捷图标/日期时间/中文/电源）+ 公司水印，全部中文
   - 通过临时标记 /etc/qianyu/demo-menu → 环境变量 QIANYU_DEMO_MENU=1 验证层叠菜单在真实 Wayland overlay 层下可 configure 并渲染（m-shot-s5-desktop8.png：开始菜单 7 项 + 重启电脑/关机完整显示）；验证后已删除标记并重建干净镜像部署
   - 调试日志已精简（仅保留启动/配置/切换壁纸/错误）；APP 日志 /var/log/qianyu/app.log
6. **镜像构建**：lfs-image-build.sh 产出 raw（稀疏 16G，实占约 3.9G），转 VDI 挂到 VirtualBox qianyu VM

### 下一步（阶段 5 续）
- 补齐桌面壳引用的应用命令：qianyu-terminal（终端模拟器）、qianyu-files（文件管理器）、qianyu-browser（Firefox 入口）、qianyu-settings（外观/输入法/模块/环境变量/开源软件致谢页）、qianyu-help-gui（使用手册）
- 接入 FireFox（Wayland 原生、中文搜索主页、恢复上次会话）、fcitx5+中文输入法、Waydroid（APK 双击安装 + 右键 打开/卸载/权限）、Wine（EXE 双击安装 + 右键卸载）、DEB 安装器
- 桌面右键菜单全中文 + 现代可爱主题统一；linux-firmware 驱动；最终 ISO 与开源同步
### 阶段 5 续（2026-12-29 第二轮）：自研界面基础库 qianyu-ui + 终端 qianyu-terminal ✅

1. **共享界面基础库 `desktop/qianyu-ui`（零外部 crate，路径依赖复用）**：
   - 扩展手写 Wayland 线协议：新增 **xdg-shell 顶层窗口**（xdg_wm_base → xdg_surface → xdg_toplevel）、**wl_seat 键盘**（wl_keyboard keymap 事件通过 recvmsg SCM_RIGHTS 取 fd；用 xkbcommon 解码 keysym / UTF-8 / Ctrl·Alt·Shift 修饰键，未收到映射时用 `xkb_keymap_new_from_names` 系统默认规则兜底）、指针滚轮（wl_pointer.axis）、xdg_toplevel states（最大化/激活）
   - **现代可爱自绘标题栏**（高 46）：渐变应用图标 + 中文标题 + 版本 + 三颗圆按钮「最小化 — / 最大化 □ / 关闭 ×」（悬停高亮，关闭粉色圆底白叉）；标题栏拖动调用 `xdg_toplevel.move`，最大化/还原、最小化、关闭均由库统一处理；向 `zxdg_decoration_manager_v1` 申请客户端装饰（client-side），保证跨合成器外观一致
   - 应用图标 `draw_app_icon`（terminal/files/settings/help/browser 五套矢量图标）；`wrap_lines` / `draw_scrollbar` / `clip_rrect` 等绘制辅助
2. **自研终端 `desktop/qianyu-terminal`（395KB）**：
   - 真实 PTY：`posix_openpt` + `grantpt` + `unlockpt` + `fork` + `setsid` + `TIOCSCTTY` + `execvp(/bin/bash -i)`，父进程用非阻塞 File 读写 master，窗口尺寸变化 `TIOCSWINSZ`
   - 终端模型：UTF-8 增量解码、CJK 宽字符双列、自动换行/滚动、2000 行历史回滚（Shift+PageUp/PageDown 或鼠标滚轮）、CSI 光标定位（H/f/A/B/C/D/E/F/G/d）、清屏 J / 删行 K / 删字符 X、OSC 标题等转义序列吞掉、SGR 忽略
   - 键盘：特殊键序列（退格/回车/Tab/Esc/方向键/Home/End/删除/插入/PgUp/PgDn）、Ctrl 组合键、普通 UTF-8 文本；`--preview <目录>` 生成界面预览 PNG；`--version`
   - 外观：深葡萄夜主题（#2A1B29）+ 顶部莓粉淡晕 + 自绘标题栏 + 莓粉游标 + 右侧滚动条
3. **构建**：`scripts/build-desktop.sh` 跳过库 crate `qianyu-ui`，RUSTFLAGS 增加 `libxkbcommon.so` 链接
4. **虚拟机实测**（`lfs-cache/vm-shot-s5-term5/6.png`）：通过临时标记 `/etc/qianyu/demo-terminal` 在 autostart 自动拉起终端（验证后已删并重建干净镜像）；`VBoxManage controlvm keyboardputstring` 注入 `echo hello-qianyu` + 回车，终端内真实 PTY 回显并执行输出 `hello-qianyu`，新提示符与粉色游标正常 —— **窗口显示 + 键盘输入 + PTY + 渲染 全链路打通**
5. 踩坑：labwc 下未走 xdg-decoration 时窗口无标题栏 ⇒ 改为客户端自绘标题栏并声明 client-side；`wl_keyboard.keymap` 读出的字符串末尾带 NUL 导致 `CString::new` 失败 ⇒ 去除 NUL 并加默认 keymap 兜底；`xkb_state_update_mask` 需 8 个参数

### 下一步（阶段 5 续）
- 基于 qianyu-ui 继续补齐：`qianyu-files`（文件管理器/回收站，--trash 模式）、`qianyu-settings`（外观/输入法/模块/环境变量/开源软件致谢）、`qianyu-help-gui`（使用手册）、`qianyu-browser`（Firefox 入口）
- 接入 Firefox、fcitx5 中文输入法（可切换）、Waydroid（APK 双击安装+右键打开/卸载/权限）、Wine（EXE 双击安装+右键卸载）、DEB 安装器、桌面右键菜单全中文、linux-firmware、最终 ISO
### 阶段 5 续（2026-12-29 第三轮）：文件管理器 / 系统设置 / 使用手册 / 提示窗 / 浏览器入口 ✅

1. **文件管理器 `desktop/qianyu-files`（507KB）**：
   - 浅色现代可爱主题（奶白 + 莓粉），左侧 8 项位置栏（主目录/桌面/文档/下载/图片/音乐/视频/回收站），当前目录高亮；工具栏「← 上一级 / 主目录 / 新建文件夹 / 移到回收站」（回收站模式变为「还原所选 / 清空回收站」）；路径胶囊显示 `主目录（/root）` 或 `~/子目录`
   - 列表行高 38：文件夹与按扩展名着色的文件图标、名称、大小/类型；双击打开目录（420ms 双击判定）、单击选中、Delete 移到回收站、Backspace/Enter/方向键导航、滚轮滚动、滚动条、底部状态栏
   - 回收站遵循 FreeDesktop 规范 `~/.local/share/Trash/{files,info}`，写入 `[Trash Info] Path=… DeletionDate=…`，还原时按 info 的 Path 移回；`--trash` 直接打开回收站；`--version`
   - 修复：侧栏「回收站」在普通模式下被误判为当前目录（side_path(8)=home 导致）→ 改为按 kind 8 单独判断；路径文案改为「主目录（/root）」
2. **系统设置 `desktop/qianyu-settings`（435KB）**：左栏 6 项——外观（三套壁纸卡片：莓粉晨光/薄荷晴空/暮光葡萄，单击写 `~/.config/qianyu/wallpaper` 并通知桌面壳实时重绘，当前项标「使用中」）、输入法（开源中文输入法说明 + fcitx5 拼音 / IBus 二选一，写入 `~/.config/qianyu/input-method`）、环境变量（三级配置说明 + 扫描 `/etc/qianyu/env.d/*.sh` 与 `~/.qianyu/env.sh` + 当前会话关键变量）、系统模块（读取 `/etc/qianyu/modules/*/meta` 列出全部模块）、关于本系统（蒙阴乾羽网络科技有限公司 / qy@qycn.cc / qy69.cn / 内核版本）、开源软件（24 项组件与许可协议，可滚动，滚轮/方向键/PgUp/PgDn 支持）；卡片宽度按窗口自适应
3. **使用手册 `desktop/qianyu-help-gui`（411KB）**：启动时解析 `/usr/share/qianyu/docs/*.md`（与 Agent 读取同一份文档），左侧目录（自动列出文件 + 内置「关于公司与系统」页），右侧白色圆角卡片中文排版（标题分级、去 markdown 标记），滚轮/键鼠滚动 + 滚动条
4. **提示窗 `desktop/qianyu-notice`（383KB）**：供脚本调用的轻量中文提示窗口（标题/正文/图标/「好的」按钮，正文自动换行、窗口高度自适应，任意点击或按键关闭）
5. **浏览器入口 `system-files/usr/bin/qianyu-browser`**：定位 Firefox（/usr/bin/firefox 等）；未安装时调用 `qianyu-notice` 弹出中文提示；已安装时准备独立配置档 `~/.mozilla/firefox/qianyu.default` 并写入 `user.js`：恢复上次会话（`browser.startup.page=3`）、主页 `about:home`（中文搜索主页，不设公司官网）、关闭英文欢迎页、`intl.locale.requested=zh-CN`、关闭遥测、`browser.tabs.inTitlebar=1`（保证窗口按钮可见可点）；`MOZ_ENABLE_WAYLAND=1` + fcitx5 输入法环境变量
6. **autostart 调试钩子**：新增 `demo-files / demo-settings / demo-help / demo-notice` 标记（默认不存在），验证后已全部删除并重建干净镜像
7. **虚拟机实测**（`lfs-cache/vm-shot-s5-files1.png`、`vm-shot-s5-set1.png`、`vm-shot-s5-notice1.png`、`vm-shot-s5-apps1..3.png`、`vm-shot-s5-clean-apps.png`）：文件管理器、系统设置（外观页三张壁纸卡片完整可见）、使用手册（目录 + 系统介绍排版 + 滚动条）、提示窗（火狐浏览器未安装提示，中文换行正常）均在真实 Wayland 桌面正常渲染；清理标记后默认桌面仅回收站/浏览器/文件管理器/终端四个图标

### 下一步（阶段 5 续）
- 补齐运行环境库栈并接入 Firefox 火狐浏览器（需 GTK3/NSS 等依赖）、fcitx5 开源中文输入法（可换）、Waydroid（APK 双击安装 + 右键 打开/卸载/权限）、Wine（EXE 双击安装 + 右键卸载）、DEB 安装器
- 桌面右键菜单全中文、linux-firmware 全量驱动、最终 ISO 与开源仓库同步

### 阶段 6（2026-12-29 第四轮）：火狐浏览器（Firefox ESR 153.9）在 Wayland 桌面跑通 ✅

1. **运行库栈（全部源码编译进 LFS，chroot 内构建）**：
   - 批次 B1（`scripts/lfs-s6-b1-inner.sh`）：xtrans 1.6.0、xorgproto 2025.1、libXau、libXdmcp、xcb-proto、libxcb 1.17.0、libX11 1.8.13、libXext、libXrender、libXfixes、libXi、libXtst、libXrandr、libXcursor、libXcomposite、libXdamage、libXinerama、alsa-lib 1.2.16.1、sqlite 3.46.1、libepoxy 1.5.10（X11+GLX+EGL）、atk 2.36.0、at-spi2-core 2.61.0、shared-mime-info 2.4、gdk-pixbuf 2.44.6（生成 loaders.cache）；iso-codes 从 Debian 包解包补充
   - 批次 B2（`scripts/lfs-s6-b2-inner.sh`）：GTK 3.24.49、NSPR 4.41（`--enable-64bit --target=x86_64-pc-linux-gnu`）、NSS 3.134（gyp+ninja 构建，安装 `dist/Release/lib/*.so*` → `/usr/lib`、`dist/public/nss/*.h` → `/usr/include/nss`、certutil/pk12util → `/usr/bin`；构建前从 Debian 包解出 gyp 0.16.2 与 python3-packaging）、libevent 2.1.12、libvpx 1.12.0（无 yasm 时 `--target=generic-gnu`，产出 libvpx.so.7）
   - 批次 B3（`scripts/lfs-s6-b3-inner.sh`）：**重编 cairo 1.18.6 启用 Xlib/XCB 后端**（`-Dxlib=enabled -Dxcb=enabled`，生成 cairo-xlib.pc/cairo-xcb.pc），**重编 GTK 3.24.49 同时启用 X11+Wayland 后端**（`-Dx11_backend=true -Dwayland_backend=true`）。原因：仅 Wayland 后端的 GTK 缺少 `gdk_x11_display_get_xdisplay` 等符号，Firefox 的 libxul 会报 `undefined symbol: gdk_x11_display_get_xdisplay` 而无法加载 XPCOM
2. **Firefox ESR 153.9（bookworm 安全版 deb，glibc≤2.35 要求，兼容 LFS glibc 2.40）**：解包到 `/usr/lib/firefox-esr`、`/usr/bin/firefox` 包装脚本；加入 **简体中文语言包** `firefox-esr-l10n-zh-cn_153.9.0esr-1~deb12u1_all.deb` → `/usr/lib/firefox-esr/browser/extensions/langpack-zh-CN@firefox-esr.mozilla.org.xpi`，配合 `intl.locale.requested=zh-CN` 实现全中文界面（标签页、菜单、新标签页、百度搜索）
3. **`system-files/usr/bin/qianyu-browser` 更新**：`user.js` 增加 `browser.search.region=CN`、隐藏书签工具栏（`browser.toolbars.bookmarks.visibility=never`）、关闭新标签页推广内容；保留恢复上次会话（`browser.startup.page=3`）、主页 `about:home`（中文搜索主页，不跳转公司官网）、`browser.tabs.inTitlebar=1`（最小化/最大化/关闭按钮可见可点）、关闭遥测
4. **autostart 调试钩子**：`demo-browser` / `demo-browser-url`（临时，验证后已删除）
5. **虚拟机实测**（`lfs-cache/vm-shot-s6-browser4.png`、`vm-shot-s6-browser5.png`）：
   - 火狐浏览器在 qianyu 桌面（labwc/Wayland）正常打开，窗口标题栏、最小化/最大化/关闭按钮清晰可见
   - 中文界面完整：标签「新标签页」、地址栏「百度搜索，或者输入网址」、新标签页中文站点快捷方式（知乎/凤凰网/微博/携程/爱奇艺）
   - 联网验证：`qianyu-browser https://qy69.cn` 正常加载蒙阴乾羽网络科技有限公司官网（HTTP/HTTPS、字体渲染中文正常）—— **火狐无法联网问题已修复**
6. 踩坑：NSS 的 `build.sh` 输出在 `nss-3.134/dist/Release` 而非 `out/Release`（初版安装脚本目录判断错误，已修）；libvpx 1.12 不支持 `--disable-asm`（无汇编器改用 `--target=generic-gnu`）；cairo 无 Xlib 后端导致 GTK 只能是 Wayland-only，最终引发 Firefox 符号缺失，需回补 cairo Xlib → GTK X11+Wayland

### 下一步（阶段 6 续）
- 接入 fcitx5 开源中文输入法（可换）、Waydroid（APK 双击安装 + 右键 打开/卸载/权限）、Wine（EXE 双击安装 + 右键卸载）、DEB 安装器
- 桌面右键菜单全中文、linux-firmware 全量驱动、最终 ISO 与开源仓库同步

### 阶段 6 续（2026-12-29 第五轮）：开源中文输入法 fcitx5 + 拼音在 Wayland 桌面跑通 ✅

1. **fcitx5 5.0.21 + 拼音输入法（bookworm 版 deb 解包安装，TUNA 镜像）**：
   - 核心：fcitx5、fcitx5-data、fcitx5-modules（含 dbus/wayland/waylandim/xim/classicui/keyboard/unicode 等插件）、libfcitx5{core7,config6,utils2,gclient2}
   - 中文输入：fcitx5-chinese-addons、fcitx5-chinese-addons-data、fcitx5-pinyin、fcitx5-module-punctuation、fcitx5-module-fullwidth、libime{core0,pinyin0,table0,data,data-language-model}、libopencc1.1 + libopencc-data
   - 运行库补齐：libfmt9、libuv1、libxcb-util1、libxcb-ewmh2、libxcb-icccm4、libxcb-keysyms1、libxcb-imdkit1、libxkbfile1、libxkbcommon-x11-0、libenchant-2-2、libmarisa0、libjson-c5(libjson-c.so.5)、libboost-{iostreams,regex,system,filesystem,locale}1.74.0
   - Debian 库目录 `/usr/lib/x86_64-linux-gnu` 写入 `/etc/ld.so.conf.d/debian-compat.conf` 并 `ldconfig`；GTK3 输入法模块 `im-fcitx5.so` 复制到 `/usr/lib/gtk-3.0/3.0.0/immodules/` 并用 `gtk-query-immodules-3.0` 生成 `immodules.cache`（含 fcitx5 项）
   - 下载/解包脚本：`scripts/lfs-s6-dl-fcitx.sh`、`scripts/lfs-s6-fcitx-extract{,2,3,4}.sh`；校验脚本 `scripts/lfs-s6-fcitx-check{,2,3}-inner.sh`、`lfs-s6-fcitx-final-inner.sh`
2. **会话集成**：
   - `system-files/usr/bin/qianyu-session`：新增**会话级 D-Bus**（`dbus-launch --sh-syntax`，无 /etc/machine-id 时 `dbus-uuidgen --ensure`）——fcitx5 通过会话总线与客户端通信，缺 D-Bus 时虽能启动但不接管按键；新增输入法环境变量：fcitx5 模式 `INPUT_METHOD=fcitx / GTK_IM_MODULE=wayland / XMODIFIERS=@im=fcitx / SDL_IM_MODULE=fcitx`，IBus 模式（用户选择且已安装 ibus-daemon 时）切换为 ibus 变量
   - **关键经验**：在 labwc（支持 text-input-v3 + input-method-v2 + input-popup-surface）下，GTK/Firefox 必须走 Wayland 原生输入（`GTK_IM_MODULE=wayland`），由 fcitx5 的 waylandim 插件处理并通过 input-popup-surface 绘制候选窗；若强制 `GTK_IM_MODULE=fcitx`（旧 GtkIMContext + dbus 前端），虽然能输入中文但 classicui 依赖 zwp_input_panel_v1，labwc 不支持 → **候选词窗口不可见**
   - `system-files/usr/bin/qianyu-browser`：去掉 `GTK_IM_MODULE=fcitx/QT_IM_MODULE=fcitx`，改为 `GTK_IM_MODULE=wayland`、`XMODIFIERS=@im=fcitx`、`INPUT_METHOD=fcitx`
   - `system-files/etc/xdg/labwc/autostart`：按 `~/.config/qianyu/input-method` 选择启动 fcitx5 或 ibus-daemon（不可用时回退 fcitx5）
   - 默认输入法配置 `system-files/etc/xdg/fcitx5/profile`：分组「默认」= keyboard-us + pinyin，默认引擎 pinyin，Ctrl+空格 切换中英文
3. **现代可爱简约候选窗主题（乾羽·莓粉）**：`system-files/usr/share/fcitx5/themes/qianyu/{theme.conf,panel.png,highlight.png}`（奶白圆角卡片 + 莓粉描边 + 莓粉高亮候选，Noto Sans CJK SC 11；PNG 由 `scripts/gen-fcitx-theme.py` 纯标准库生成）+ `system-files/etc/xdg/fcitx5/conf/classicui.conf` 指定 Theme=qianyu
4. **虚拟机实测**（`lfs-cache/vm-shot-s6-ime*.png`）：
   - `vm-shot-s6-ime4/5.png`（第一阶段 GTK_IM_MODULE=fcitx + D-Bus）：Ctrl+空格 切换成功，输入 `nihao` 出现下划线预编辑，空格上屏「你好」——但无候选窗
   - `vm-shot-s6-ime7/8.png`（改为 GTK_IM_MODULE=wayland）：输入 `zhongguo` 预编辑 + **候选列表窗可见**（中国/种过/中/重/…），空格上屏「中国」
   - `vm-shot-s6-ime9.png`（主题生效）：候选窗变为白底圆角卡片 + 莓粉边框，首候选莓粉高亮，界面风格与桌面一致
   - 验证用临时标记与测试页已删除，干净镜像已重新生成并部署

### 下一步（阶段 6 续）
- Waydroid（APK 双击安装 + 桌面快捷方式 + 右键 打开/卸载/权限管理）、Wine（EXE 双击安装 + 右键卸载）、DEB 安装器
- 桌面右键菜单全中文、linux-firmware 全量驱动、最终 ISO 与开源仓库同步

### 阶段 6 续（2026-12-29 第六轮）：桌面右键菜单全中文 ✅

1. **qianyu-desktop 桌面壳新增右键菜单**（`desktop/qianyu-desktop/src/main.rs`）：
   - 桌面背景图层输入区域由“仅 4 个图标矩形”改为全屏 `InputMode::Full`，空白桌面可接收右键；`Ev::Button` 新增 `0x111`（右键）→ `right_click()`
   - 新增 `MenuKind::Ctx { x, y, icon }` 与 `Kind::MenuCtx(icon)`、`draw_menu_ctx()`（奶白圆角卡片 + 莓粉描边 + 悬停莓粉高亮 + 彩色圆点，字体 Noto Sans CJK SC Bold 14px，全中文）
   - **空白桌面右键 5 项**：更换壁纸、打开终端、打开文件管理器、系统设置、刷新桌面
   - **桌面图标右键 3 项**：打开、属性（qianyu-notice 弹窗显示名称/命令/归属/公司）、刷新桌面；菜单位置按屏幕边界自动收拢，不溢出
   - 调试钩子：环境变量 `QIANYU_DEMO_CTX=1|icon` + autostart 的 `/etc/qianyu/demo-ctx` 标记（默认不存在）；验证后已从镜像移除
2. **验证**：
   - 本地预览（chroot 内运行 `--preview`）：`lfs-cache/preview-ctx/ctx-desktop.png`、`ctx-icon.png`
   - 虚拟机实测：`lfs-cache/vm-shot-s6-ctx1.png`（右键菜单在桌面正常展开、中文字体清晰、风格与桌面一致）；清理后干净镜像 `lfs-cache/vm-shot-s6-ctx-clean.png`（默认桌面无任何菜单/标记）
3. 当前 VM 状态：干净镜像运行中（qianyu 桌面），`/etc/qianyu/demo-ctx` 已删除。

### 下一步（阶段 6 续）
- DEB 安装器（qianyu-deb：双击/右键安装、依赖补齐提示）
- Waydroid（APK 双击安装 + 桌面快捷方式 + 右键 打开/卸载/权限管理）→ 需源码编译 waydroid/gbinder（Debian 包需 glibc 2.41，与 LFS 2.40 不兼容）
- Wine（EXE 双击安装 + 右键卸载）
- linux-firmware 全量驱动、最终 ISO 与开源仓库同步

### 阶段 6 续（2026-12-29 第七轮）：DEB 软件包安装器 qianyu-deb ✅

1. **新增 Rust 桌面应用 `qianyu-deb`（`desktop/qianyu-deb`，纯 Rust + qianyu-ui，不依赖 dpkg）**：
   - 自研 .deb 解析：用 binutils `ar` 解包 → 识别 `control.tar.*` / `data.tar.*` → 自动按扩展名调用 `xz/zstd/gzip/bzip2 -dc | tar -xf -`（兼容 bookworm 的 xz 与 trixie 的 zstd 包）
   - 校验：必须是有效 .deb、包含 Package 字段、架构必须为 amd64 / all（否则提示中文错误）
   - 安装：数据解压到 `/`，写入安装清单 `/var/lib/qianyu-deb/installed/<包名>.list`（含来源/版本/文件列表，供卸载）；尽力执行 `postinst configure`（非交互、失败不中断，日志 `/var/lib/qianyu-deb/log/<包名>.log`）；自动运行 `ldconfig`
   - 卸载：`qianyu-deb --uninstall <包名>` 按清单删除文件、逆序清理空目录、删除记录并刷新链接库
   - 图形界面（`qianyu-deb <文件.deb>`，640×520 固定窗口，奶白+莓粉现代可爱风格）：顶部信息卡（DEB 图标、包名、版本·架构·安装大小、维护者）、软件包说明（自动折行最多 5 行）、进度条+百分比+阶段提示、成功/失败提示条、按钮「取消 / 安装 → 正在安装… → 完成/关闭」；后台线程安装，界面不卡顿
   - 命令行：`--cli <deb>` 静默安装（输出 `PROGRESS=百分比|提示` 与 `QIANYU_DEB_OK|摘要`）、`--info <deb>`、`--uninstall <包名>`、`--preview <目录>`（开发预览）
2. **文件管理器联动（`desktop/qianyu-files`）**：
   - 双击 `.deb` 文件自动用 `/usr/bin/qianyu-deb` 打开中文安装器；列表里 deb/apk/exe 文件使用不同彩色标识
   - 更新 `/usr/share/qianyu/docs/02-使用教程.md` 的「安装软件」「桌面右键」说明
3. **验证**：
   - 本地预览：`lfs-cache/preview-deb/confirm.png`、`installing.png`、`done.png`
   - chroot 实测（`scripts/lfs-s6-deb-selftest.sh`，用 Debian 官方 hello_2.10-3_amd64.deb）：`--info` 正确输出包信息；`--cli` 安装成功（143 个文件，`/usr/bin/hello` 可执行）；`--uninstall hello` 删除 49 个文件并清理全部目录与记录，无残留
   - 虚拟机实测：`lfs-cache/vm-shot-s6-deb1.png`（双击/打开 .deb 后安装器窗口在桌面显示，中文清晰、风格统一）；验证后清理 demo-deb 标记与示例包并重建干净镜像
4. 调试钩子：`/etc/qianyu/demo-deb`（内容为 .deb 路径，autostart 以 3 秒延迟拉起安装器；默认不存在）

### 下一步（阶段 6 续）
- Wine（EXE 双击安装 + 桌面快捷方式 + 右键卸载）
- Waydroid（APK 双击安装 + 桌面快捷方式 + 右键 打开/卸载/权限管理）→ 需源码编译 waydroid/gbinder（Debian 包需 glibc 2.41，与 LFS 2.40 不兼容）
- 桌面动态快捷方式支持（~/.local/share/applications 或桌面目录）
- linux-firmware 全量驱动、最终 ISO 与开源仓库同步

### 阶段 6 续（2026-12-29 第八轮）：Windows 应用支持（内置 Wine 9.0 + qianyu-exe 安装器 + 桌面动态快捷方式）✅

1. **内置 Wine 9.0 兼容层（从源码编译，采用新 WoW64 模式）**：
   - 源码 `wine-9.0.tar.xz`（winehq 官方源），用 Debian bookworm 的 mingw-w64 交叉工具链（放在 `/sources/s6/mingw/root`，不进入最终镜像）编译 i386 / x86_64 PE 模块
   - configure 选项：`--prefix=/usr --enable-archs=x86_64,i386 --disable-tests --without-pulse --without-gstreamer --without-gphoto --without-sane --without-cups --without-gnutls --without-oss --without-netapi --without-krb5 --without-v4l2 --without-usb --without-opencl --without-pcap --without-osmesa --without-vulkan`（LFS 无 pulse/mesa 等，关闭可选依赖；探测到 wayland-client 1.23.1，成功构建 winewayland.drv）
   - 编译后执行 `strip` 去除调试符号，`/usr/lib/wine` 从 1.3G 压缩到 520M；系统镜像干净体积约 6.2G
   - Wine 9 图形驱动由注册表 `HKCU\Software\Wine\Drivers` 的 `Graphics=wayland` 启用（README：explorer/desktop.c 读取该值加载 `winewayland.drv`），qianyu-exe 在首次初始化兼容层时自动写入
2. **新增 Rust 桌面应用 `qianyu-exe`（`desktop/qianyu-exe`，纯 Rust + qianyu-ui）**：
   - 自研 PE 解析：检查 MZ / PE 头，识别 32 位 x86、64 位 x64、ARM/ARM64；文件太小或非 PE 文件给出中文错误提示
   - 安装流程（后台线程，界面不卡顿）：读取程序信息 → 创建 `~/.local/share/qianyu/apps/<标识>/` → 复制程序为 `app.exe` → 首次初始化 Wine 兼容层 `~/.local/share/qianyu/wineprefix`（`wineboot --init` + 写入 Wayland 图形驱动注册表）→ 写入应用信息 `meta.conf` → 在 `~/.local/share/qianyu/desktop/<标识>.conf` 创建桌面快捷方式（cmd 为 `qianyu-exe --launch <标识>`，uninstall 为 `qianyu-exe --uninstall <标识>`，icon=exe）→ 以分离进程启动程序（日志 `/var/log/qianyu/wine.log`）
   - 卸载：删除应用目录与桌面快捷方式；可重复安装同名程序时自动编号（app、app2…）
   - 图形界面（640×520，淡紫+奶白现代可爱风格）：顶部信息卡（紫色 EXE 图标、程序名、32/64 位与架构、文件大小、内置 Wine 说明）、安装说明、进度条+百分比+阶段提示、成功/失败提示条、按钮「取消 / 安装并运行 → 正在安装… → 完成 / 关闭」；支持 Esc 关闭（安装中除外）
   - 命令行：`--cli <exe>`（输出 `PROGRESS=百分比|提示`、`QIANYU_EXE_OK|摘要`）、`--info <exe>`、`--launch <标识>`、`--uninstall <标识>`、`--preview <目录>`
   - 修复：初始化兼容层不再用管道捕获 wineboot 输出（wineserver 会继承管道导致永久等待），改为重定向到日志文件并等待退出码
3. **桌面动态快捷方式（`desktop/qianyu-desktop`）**：
   - 新增 `DynIcon` 机制：读取 `~/.local/share/qianyu/desktop/*.conf`（key=value：slug/name/cmd/uninstall/icon），桌面每列最多 5 行，按签名自动刷新；exe 紫色四格窗图标、apk 薄荷绿安卓机器人图标；名称过长自动截断加省略号
   - 单击启动 cmd；右键动态图标弹出 4 项中文菜单「打开 / 卸载 / 属性 / 刷新桌面」；卸载执行 uninstall 并立即移除快捷方式、刷新桌面并弹出中文提示；属性显示名称/标识/启动命令/卸载命令/归属/公司
4. **文件管理器联动（`desktop/qianyu-files`）**：双击 `.exe` 自动调用 `/usr/bin/qianyu-exe` 打开「Windows 应用安装器」
5. **文档与调试钩子**：`/usr/share/qianyu/docs/02-使用教程.md` 增加 Windows 应用（.exe）章节；autostart 增加 `/etc/qianyu/demo-exe` 钩子（默认不存在）
6. **验证**：
   - mingw 交叉编译测试程序：32 位 `qianyu-test32.exe`、64 位 `qianyu-test64.exe`（Win32 窗口）与控制台 `smoke32.exe`
   - chroot 冒烟（`scripts/lfs-s6-wine-probe.sh`）：`wine --version` = wine-9.0；`wine cmd /c ver` 输出 Microsoft Windows 10.0.19043；`wine smoke32.exe` 输出 `QIANYU-WINE-SMOKE-32`（32 位正常工作，验证新 WoW64）；`wine reg add` 成功写入 `"Graphics"="wayland"`；strip 后复测通过
   - chroot 全流程（`scripts/lfs-s6-exe-clitest.sh`）：`--info` 正确识别 32/64 位；`--cli` 安装成功并生成桌面快捷方式，兼容层初始化完成，Wine 成功启动 `app.exe` 进程；`--uninstall` 清理应用目录与快捷方式
   - 本地预览：`lfs-cache/preview-exe/{confirm,installing,done}.png`、`lfs-cache/preview-ctx/ctx-dyn.png`（动态图标 + 右键菜单）
   - 虚拟机实测：`lfs-cache/vm-shot-s6-exe1.png`（Windows 应用安装器窗口显示「示例工具 32 位 x86 16.5 KB」+ 桌面动态图标「示例软件」）；验证后清理演示标记/示例程序并重建干净镜像，`lfs-cache/vm-shot-s6-exe-clean.png`
   - 说明：Wine 的 Wayland 窗口在真实桌面会话下的显示效果待下一步在虚拟机中点击「安装并运行」进一步确认（无头测试环境无 Wayland 显示）

### 阶段 6 续（第八轮补充）：Wine 实机验证与首次启动加速 ✅

1. **真机 Wayland 窗口验证**：在虚拟机真实桌面会话（labwc + 自研桌面壳）中通过 `qianyu-exe --cli` 安装并启动 32 位测试程序，Wine 9 的 `winewayland.drv` 成功在 Wayland 桌面显示窗口（`lfs-cache/vm-shot-s6-exe-win.png`：窗口标题与内容「qianyu 示例程序」正常渲染，桌面同时出现动态快捷方式「示例工具」）。验证了「双击 .exe → 安装 → 桌面快捷方式 → 运行」全链路在真实桌面可用。
2. **预置 Wine 兼容层模板（加速首次安装）**：
   - 新增 `scripts/lfs-s6-wine-template.sh`：在 chroot 内执行 `wineboot --init` → `wineserver -w` 等待全部后台进程退出 → `wine reg add HKCU\Software\Wine\Drivers Graphics=wayland` → 复制到 `/usr/share/qianyu/wineprefix-template`（约 443M，已设置 `Graphics=wayland`，含 `.qianyu-ready` 标记），并自检（`wow64.dll` 大小 223455 与新鲜前缀一致、`smoke32.exe` 运行输出正常）
   - `qianyu-exe`：首次配置兼容环境时优先 `cp -al` 硬链接复制模板到 `~/.local/share/qianyu/wineprefix`（不占额外磁盘、秒级完成），注册表 `*.reg` 做真实拷贝保证每用户独立；模板不存在时回退到 `wineboot --init` 流程
   - 修复踩坑记录：① 初始化时不能用管道捕获 wineboot 输出（wineserver 继承管道导致永久阻塞），已改为重定向到日志并读取退出状态；② 生成模板时必须 `wineserver -w` 等待写完再复制，否则会复制到写了一半的 `wow64.dll`（223453 vs 223455 字节），导致 `init_wow64 could not load wow64.dll c0000130`
   - 运行日志默认 `WINEDEBUG=${QIANYU_WINEDEBUG:-fixme-all,err+all}`（只记录错误，便于排查，用户可用环境变量覆盖）
3. **验证补充**：虚拟机内 `qianyu-exe --cli` 从模板初始化耗时 1 秒内完成（日志时间戳同秒），Wine 成功启动 `app.exe` 并显示窗口；测试后已清理 `/root/下载`、`/root/.local`、autostart 测试钩子并重建干净镜像（约 6.9G）

### 阶段 6 续（2026-12-29 第九轮）：内置安卓环境（Waydroid + qianyu-apk）✅

1. **Waydroid 安卓环境（离线镜像 + 软件渲染 + 多窗口）**：
   - 内置 LineageOS 20 x86_64 镜像（`/usr/share/waydroid-extra/images/{system.img,vendor.img}`），`/usr/bin/qianyu-android-init` 首次初始化写入软件渲染属性：`ro.hardware.gralloc=default`、`ro.hardware.egl=angle`、`ro.hardware.vulkan=pastel`、`persist.graphics.egl=angle`、`persist.waydroid.multi_windows=true`
   - 宿主补丁 `scripts/lfs-s6-patch-waydroid-immersive.sh`：修改 `/usr/lib/waydroid/tools/actions/app_manager.py`，不再设置 `policy_control=immersive.status=*` / `immersive.full=*`，避免每次打开应用触发显示配置变化与 HWC 热插拔竞态导致 SurfaceFlinger 空指针崩溃（`android::DisplayDevice::getId()`）；同时保留 `scripts/lfs-s6-patch-waydroid-noapparmor.sh`（移除 lxc apparmor 限制）
   - 图形栈问题定位（logcat）：`SurfaceFlinger: Connecting HAL display 1` 热插拔与 HWUI `getPhysicalDisplayIds` 竞态触发 SF SIGSEGV；补丁后应用启动热插拔从约 8 次降为 2 次
2. **Rust 安装器 `desktop/qianyu-apk`**：
   - 双击 APK → 中文图形安装器（640×520 奶白薄荷风格，读取应用信息 → 复制安装包 → 启动安卓环境 → `waydroid app install` → 创建桌面快捷方式 `~/.local/share/qianyu/desktop/<标识>.conf`（icon=apk）→ 启动应用）
   - 桌面快捷方式：双击/单击打开，右键菜单「打开 / 权限管理 / 卸载 / 属性 / 刷新桌面」；卸载同时执行安卓内 `pm uninstall` 并清理应用目录、快捷方式
   - 权限管理：解析 APK 声明的危险权限并展示中文名称/用途，可逐项 `pm grant/revoke`
   - 启动健康检查与自动修复：`launch_pkg` 记录启动前 SurfaceFlinger 进程号，启动后检测 SF 是否崩溃/重启，必要时重启 HWC（init 联动重启 SF）并等待稳定、重置 `waydroid.active_apps` 后重新拉起应用
   - 命令行：`--cli <apk>`、`--info <apk>`、`--launch <标识>`、`--uninstall <标识>`、`--perm-list/--perm-set`、`--permissions <标识>`；日志 `/var/log/qianyu/android.log`
3. **虚拟机联调验证（scripts/lfs-s6-android-vm-test.sh + vm-android-logs.sh）**：
   - test25（单窗口 multi_windows=false）：应用全屏稳定显示 65s+，但 `setprop waydroid.active_apps none` 后再次拉起重绘窗口不显示、`waydroid session stop` 重启会话需 53s，因此放弃单窗口方案，保留多窗口
   - test29（多窗口 multi_windows=true + 不设置沉浸策略）：安装计算器 APK → 窗口正常显示（`lfs-cache/wd-test22-06.png` 同类布局：居中独立窗口 + 返回/最小化/最大化/关闭按钮）→ `am force-stop` 后第 2 次启动耗时 4s → 第 3 次启动耗时 5s；全过程 SurfaceFlinger pid 93、HWC composer pid 77 保持不变、`service check SurfaceFlinger` = found → 卸载成功，`pm list` 无残留，桌面快捷方式与应用目录均已清空（`vm/shots/t29-*.png`）
   - 说明：多窗口标题栏为安卓系统自带的深色标题栏，与桌面浅色主题存在风格差异，后续可继续美化
4. **文档**：系统手册 `/usr/share/qianyu/docs/02-使用教程.md` 增加安卓应用安装/使用/权限/卸载/命令行/排障完整章节；`03-Agent开发指南.md` 增加 Waydroid 关键路径与排障命令
5. **调试钩子**：`/etc/qianyu/demo-android`（调用 `/root/android-test.sh` 进行虚拟机自动化测试），测试完成后必须删除并重建干净镜像

### 阶段 6 续（2026-12-30 第十轮）：全量硬件固件注入（linux-firmware）✅

1. **固件来源与注入**（`scripts/lfs-s5-inject-firmware.py`，WSL root 运行）：
   - 从 USTC Debian 镜像下载 `firmware-nonfree 20261124-1` 全部 29 个二进制包（`firmware-iwlwifi`、`firmware-realtek`、`firmware-atheros`、`firmware-mediatek`、`firmware-brcm80211`、`firmware-amd-graphics`、`firmware-intel-graphics`、`firmware-nvidia-graphics`、`firmware-intel-sound`、`firmware-misc-nonfree`、`firmware-libertas`、`firmware-qcom-soc` 等）
   - 叠加 `firmware-nonfree 20250410-2` 旧包、Debian 主仓库 `wireless-regdb 2026.09.03-1`（`regulatory.db` / `.p7s`）与 `firmware-linux-free 20241210-3`，再从上游 `linux-firmware-20240513` / `20230210` 归档补齐 6.8 内核仍会请求的 API 86 iwlwifi 等旧固件
   - 内核配置 `CONFIG_FW_LOADER_COMPRESS` 未开启，注入脚本自动解压 `.xz/.zst`（本批 Debian 固件均为未压缩文件）
2. **LFS 安装结果**：`/usr/lib/firmware`（`/lib -> usr/lib`）约 **3631 个固件文件 + 3465 个符号链接，1.4 GiB**；覆盖 WiFi/蓝牙（Intel/Realtek/MediaTek/Atheros/Broadcom）、AMD/Intel/NVIDIA 显卡、声卡、摄像头、打印机、USB 与笔记本触控板等。`regulatory.db -> regulatory.db-debian`，已清理 `ipw2x00.LICENSE` 断链。
3. **驱动模块核对**：内核 6.8.12-qianyu 共 253 个模块、`modinfo -F firmware` 列出 1474 条固件名（含通配符/可选名称），已满足 1402 条；剩余 72 条为内核 `MODULE_FIRMWARE` 中标记但上游从未随 linux-firmware 发布的旧版/可选固件名（如 ath10k 旧版 `firmware-4.bin`、ath6k bdata、mrvl 旧型号、amdgpu 可选微码），不影响对应驱动正常探测与使用。
4. **文档**：`/usr/share/qianyu/docs/02-使用教程.md` 增加“无线网卡/蓝牙/打印机等硬件”FAQ；`03-Agent开发指南.md` 更新固件路径、容量与注入方式。
5. **验证**：重建干净 raw 镜像并转 VDI，在 VirtualBox 虚拟机启动确认桌面正常（仅回收站/浏览器/文件管理器/终端 4 个默认图标）；离线核对镜像内固件目录、模块与 `regulatory.db` 符号链接。

### 阶段 7（2026-12-30 第十一轮）：最终 ISO、硬盘安装器与开源发布 ✅

1. **Rust 硬盘安装器 `desktop/qianyu-install`**（纯 Rust + 自研 `qianyu-ui`，约 540 KB）：
   - 中文图形界面（640×580，现代莓粉风格）：磁盘列表（型号/容量/挂载状态）、确认清空页、进度条、完成/失败页；支持 `--list-disks`、`--cli --disk /dev/sdX --yes`、`--preview <目录>`。
   - 安装流程：保护性 MBR + 主/备 GPT（CRC32 校验）→ p1 1 MiB BIOS boot、p2 64 MiB EFI 系统分区、p3 剩余空间 ext4（卷标 `qianyu-root`）→ 偏移写入预置 `esp.img`（含 UEFI `BOOTX64.EFI`）→ `BLKRRPART` 重读分区 → 创建 ext4 → 挂载并 `cp -a` 复制完整系统 → 写 `/etc/fstab`（UUID）与中文 GRUB 配置 → chroot 执行 `grub-install --target=i386-pc` 安装 BIOS 引导；同时支持传统 BIOS 与 UEFI 双启动。
   - 桌面 `qianyu-desktop` 新增 `install` 专属渐变图标与右键菜单（打开 / 属性 / 刷新桌面，不显示「卸载」）。
2. **Live 启动链路**（`scripts/lfs-live-init` + `scripts/lfs-iso-build.sh`）：
   - 自建 busybox initramfs（约 1.5 MB，含 glibc 动态库）：挂载 devtmpfs/proc/sys → 扫描光驱/USB/虚拟磁盘寻找 `/qianyu/rootfs.squashfs` → loop 挂载 SquashFS → tmpfs（80% 内存）+ overlay 合并可读写根 → 绑定 `/opt/qianyu-live/{rootfs,cdrom}` → 写入 `/etc/qianyu/live-mode` 与 `qianyu-install.conf` 桌面项 → `switch_root /sbin/init`。
   - 实测发现内核仅启用 `CONFIG_SQUASHFS_ZLIB`（未启用 zstd/xz），SquashFS 改用 gzip 压缩（约 3.4 GiB）；`qianyu.install=1` 由启动菜单第二项传入，桌面启动后自动打开安装器；`qianyu.debug=1` 输出启动诊断。
   - GRUB 中文菜单含试用体验、安装到硬盘、兼容模式、重启、关机；ISO 为 BIOS + UEFI 混合启动，卷标 `QIANYU_1_0`，BIO/UEFI El Torito 双引导镜像。
3. **最终 ISO**：`/root/qianyu-lfs/iso/qianyu-1.0.0-amd64.iso`（3,667,847,168 字节，约 3.42 GiB），SHA256 `9671e0aca32509453508a8deee7511dbc0f3b2248cf1cde255fbc189fb25ac17`；复制到 `vm/qianyu/qianyu-1.0.0-amd64.iso`。
4. **虚拟机验证**：
   - BIOS 启动：中文 GRUB 菜单正常显示；Live 桌面正常进入，默认 4 图标 + 试用桌面「安装 qianyu」专属图标（截图 `vm/shots/iso-grub.png`、`iso-final-live.png`）；启动菜单第二项自动打开中文安装器并正确识别 `/dev/sda 16.0 GiB`（截图 `iso-final-install.png`）。
   - UEFI 启动：临时 EFI 虚拟机（VirtualBox `--firmware efi` + 3D 加速）中文 GRUB 菜单与 Live 桌面均正常（截图 `uefi-grub.png`、`uefi-desktop3.png`；未开 3D 加速时虚拟显卡不满足 Wayland，会落到控制台，属虚拟机显卡配置限制）。
   - 已删除临时 EFI 虚拟机；主虚拟机 `qianyu` 已用当前 LFS 重建 raw→VDI（`qianyu-disk-final.vdi`），BIOS 启动确认安装态桌面仅 4 个默认图标（截图 `final-installed.png`），光盘仍挂载在 SATA 端口 1 便于启动/安装测试，启动顺序为硬盘优先。
5. **文档与开源**：系统内 `02-使用教程.md` 增加“从安装光盘安装到硬盘”，`03-Agent开发指南.md` 增加“系统镜像与安装器”；仓库新增 `qianyu-1.0.0-发布说明.md` 并重写 `qianyu-交付说明.md` / `README.md`，同步 Gitee 与 GitHub。

### 阶段 8（2026-12-30 第十二轮）：修复中文输入法（默认拼音、候选窗可见） ✅

1. **根因定位（虚拟机实测）**：
   - fcitx5 5.0.21 的 `waylandim` 前端能正常绑定 labwc 的 `zwp_input_method_manager_v2`，但火狐浏览器通过 `GTK_IM_MODULE=wayland` 的 GTK 原生模块无法把编辑事件接入 fcitx5（查看 Firefox 进程已加载 `im-wayland.so`，仍只显示裸拼音）；同时 fcitx5 默认 `ActiveByDefault=False`，开机后处于英文键盘状态，用户必须先按 Ctrl+空格 才能打拼音，而面板“中文”只是静态指示。
2. **修复内容**：
   - `system-files/usr/bin/qianyu-session`：fcitx5 模式改为 `GTK_IM_MODULE=fcitx`、`QT_IM_MODULE=fcitx`，保留 `XMODIFIERS=@im=fcitx`、`SDL_IM_MODULE=fcitx`、`INPUT_METHOD=fcitx`（IBus 分支不变）。
   - `system-files/usr/bin/qianyu-browser`：改用 `GTK_IM_MODULE=fcitx`、`QT_IM_MODULE=fcitx`，保留 `MOZ_ENABLE_WAYLAND=1`、`GDK_BACKEND=wayland`。
   - 新增 `system-files/etc/xdg/fcitx5/config`：`[Behavior] ActiveByDefault=True`，开机即进入中文拼音状态；`scripts/lfs-sync-systemfiles.sh` 同步时去 CRLF 并设置权限。
   - 系统内 `02-使用教程.md` 第 7 节补充默认中文输入、候选窗选词与 Ctrl+空格 切换说明。
3. **虚拟机验证**：重建 raw→VDI 启动安装态系统，通过 `qianyu-browser` 打开火狐，地址栏直接输入 `nihao` 即出现粉色候选窗（1. 你好 2. 你 3. ✋ …），空格上屏「你好」；按 Ctrl+空格 可切回英文键盘。全程无需额外配置。
4. **同步**：重建 raw 镜像并转换为 `vm/qianyu/qianyu-disk-final.vdi`；重建最终 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,667,847,168 字节，约 3.42 GiB），SHA256 `38f167cb62345ff19c35dc616a969188777346b2e957a9d966fb77d0af478a1c`；截图 `docs/screenshots/ime-candidates.png`（候选窗）、`docs/screenshots/ime-committed.png`（已上屏「你好」）；推送 Gitee / GitHub。

### 阶段 9（2026-12-30 第十三轮）：统一系统显示名称为 qianyu OS 1.0.0 ✅

1. **系统标识**：`/etc/os-release` 更新为 `NAME="qianyu OS"`、`VERSION="1.0.0"`、`VERSION_ID="1.0.0"`、`PRETTY_NAME="qianyu OS 1.0.0"`（`ID=qianyu` 保持兼容）；同步 `/etc/lsb-release`、`/etc/issue`、`/etc/motd`、`/etc/qianyu-release`、`/etc/qianyu-version`，并纳入 `system-files/etc/` 与 `scripts/lfs-sync-systemfiles.sh` 的 CRLF 清理 / 权限处理。
2. **自研组件**：`qianyu-settings` 关于本系统、侧栏与页脚；`qianyu-desktop` 右下角水印；`qianyu-ui` 标题栏统一显示 `qianyu OS 1.0.0`；各窗口标题统一为 `… — qianyu OS`；`qianyu` 命令行（`version` / `status` / `--json` / 系统自检 / 帮助）输出 `qianyu OS 1.0.0`；`qianyu-install`、`qianyu-help-gui`、`qianyu-terminal` 示例同步更新；全部 Rust 桌面组件重新编译。
3. **启动与安装**：`scripts/lfs-image-build.sh` GRUB 菜单、`scripts/lfs-iso-build.sh` GRUB 菜单 / `qianyu-version` / RELEASE.txt / product-name、`scripts/lfs-autologin.sh` tty 欢迎横幅统一为 `qianyu OS 1.0.0`；系统内 `01-系统介绍.md`、`02-使用教程.md` 同步。
4. **验证与同步**：重建 raw 镜像并转换为 `vm/qianyu/qianyu-disk-final.vdi`；重建最终 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,667,847,168 字节，约 3.42 GiB），SHA256 `ddc50876a605dc93cbd170349a47d8a49b7a440422f34d777b7e545959364f97`；虚拟机启动确认桌面右下角 `qianyu OS 1.0.0 · 蒙阴乾羽网络科技有限公司`、终端与设置窗口标题 `… — qianyu OS`、标题栏右侧 `qianyu OS 1.0.0`、设置页脚 `qianyu OS 1.0.0 · 系统设置`（截图 `docs/screenshots/brand-desktop.png`、`brand-terminal.png`、`brand-settings.png`）；SquashFS 校验 `etc/os-release`、`etc/motd` 与 GRUB 菜单均为 `qianyu OS 1.0.0`；推送 Gitee / GitHub。

### 阶段 10（2026-12-30 第十四轮）：修复实体机 USB 启动（等待 USB 枚举 + 全设备扫描） ✅

1. **现象与根因**：惠普笔记本从实体 U 盘启动时进入诊断 shell，出现“无法访问 tty”提示（并非内核 panic）。检查 `scripts/lfs-live-init` 发现 `/init` 在内核刚启动时只扫描固定设备 `sda/sdb` 等，未等待实体机 USB 存储枚举完成；且标准输入未重定向到 `/dev/console`，导致诊断 shell 提示无法访问 tty。
2. **修复内容**：`scripts/lfs-live-init` 开头改为 `exec </dev/console >/dev/console 2>&1`；安装介质查找改为最多等待 30 秒（每秒重试），扫描 `/dev/sr0..3`、`/dev/vd*`、`/dev/sd*`、`/dev/nvme*`、`/dev/mmcblk*`，兼容 U 盘在不同机型上被识别为 `sda`、`sdb`、`sdc` 等情况。
3. **产物与同步**：重建最终 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,667,845,120 字节），SHA256 `a0ac3ab662cbe822c486d0fb5b17185b487fd2e1ef08d4adb785dc0a9fbde949`；重新写入同一安装 U 盘并校验首尾扇区；同步 Gitee / GitHub。

### 阶段 11（2026-12-30 第十五轮）：集成 AMD / Intel / NVIDIA 开源显卡驱动与 nomodeset 安全 fallback ✅

1. **内核与固件核查**：内核 `6.8.12-qianyu` 已启用 `CONFIG_DRM_AMDGPU=m`、`CONFIG_DRM_RADEON=m`、`CONFIG_DRM_I915=m`、`CONFIG_DRM_NOUVEAU=m`、`CONFIG_DRM_SIMPLEDRM=y` 等；`linux-firmware` 中 amdgpu / i915 / xe / nvidia / radeon 固件已全量在内核模块树中。
2. **LLVM 多后端重建**：原 LLVM 19.1.7 仅编译了 X86 后端，无法满足 AMD `radeonsi`（AMDGPU）与 NVIDIA `nouveau` 的编译/运行依赖；使用 `scripts/lfs-s11-llvm-inner.sh` 重建为 `X86;AMDGPU;NVPTX` 三后端并安装 `libLLVM` 19.1.7。
3. **Mesa 用户态重建**：由原仅 `llvmpipe/softpipe/svga` 改为 Mesa 24.2.4 + `scripts/lfs-s11-gpu-mesa-inner.sh`，启用 Gallium 驱动 `swrast,svga,radeonsi,crocus,nouveau`（硬件加速覆盖 AMD GCN+、Intel Gen4-7.5、NVIDIA nouveau，其余回退软件 `llvmpipe`）；清理旧 `libgallium-25.2.6.so` 与 `gbm/dri_gbm.so`，`ldd libEGL.so.1.0.0` 确认链接 `libgallium-24.2.4.so`。
4. **GRUB 默认菜单调整**：`scripts/lfs-iso-build.sh` 默认项改为「启动 qianyu OS 1.0.0（推荐，AMD/Intel/NVIDIA 开源显卡驱动）」，并预置「启动…（安全模式 fallback：nomodeset）」与对应的安装菜单项，`timeout=10`。
5. **边界说明**：当前构建环境缺少 Clang CLC 工具链，Mesa 未编入 Intel `iris`；Intel Gen8+ 核显仍由内核 `i915` 驱动显示并可回退 `llvmpipe/simpledrm` 软件渲染。`nomodeset` 会关闭 KMS，Wayland 合成器无 DRM 设备，因此 fallback 项进入中文诊断控制台（不黑屏、无 panic），日常图形桌面使用默认推荐项。
6. **验证与产物**：重建最终 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,691,917,312 字节，约 3.44 GiB），SHA256 `f2550a97c88e9a9af32309228784447d23182c245718feccd325ce613c513042`；VirtualBox 以默认推荐项启动进入 Live 桌面（截图 `vm/shots/gpu-iso-boot.png`），选择 nomodeset fallback 进入中文诊断控制台（截图 `vm/shots/gpu-iso-nomodeset.png`）；同步 Gitee / GitHub。
### 阶段 12（2026-12-30 第十六轮）：制作 PE + qianyu OS 双启动 U 盘（Ventoy）并修复 Ventoy 启动 ✅

1. **双启动盘**：使用 Ventoy 1.1.19（GPT + exFAT）安装到 U 盘（Disk 1，已获用户授权清空）；使用官方微PE工具箱 64 位 V2.3 生成 `WePE_64_V2.3.iso`（227,559,424 字节，SHA256 `1D96B132173489AADD6680531A0963E501907AB0C85CF2EFBCFD89BBBA57006F`）；U 盘数据区根目录写入 `qianyu-1.0.0-amd64.iso`、`WePE_64_V2.3.iso`，并配置 `/ventoy/ventoy.json` 中文菜单别名「qianyu OS 1.0.0（安装 / 试用）」「微PE工具箱 64位 V2.3（电脑维护 PE）」；旧的 WIM / wimboot 插件已从 U 盘移除。
2. **Ventoy 启动问题定位与修复**：
   - 旧 initramfs 在挂载 devtmpfs 前执行 `exec </dev/console`，而 Ventoy 链式引导会先删除 `/dev`，导致 `/dev/console` 不存在、PID1 退出并触发 `Attempted to kill init` 内核 panic；已将 `scripts/lfs-live-init` 改为先挂载 devtmpfs、创建 `/dev/console` 后再重定向控制台。
   - Ventoy normal mode 下 ISO 作为文件存放在 U 盘 exFAT 分区，没有 `/dev/sr0` 或 `/dev/mapper/ventoy`；在 initramfs 中内置 `exfat.ko`，`lfs-live-init` 增加回退流程：挂载 U 盘 exFAT 分区 → `losetup /dev/loop0` 挂载 ISO → 再以 `/dev/loop1` 挂载 `qianyu/rootfs.squashfs`。
3. **重建与验证**：重建最终 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,691,972,608 字节，约 3.44 GiB），SHA256 `260538554d7ee3fba54b16caf28a4cc8f7cb09735c89aa31bf5657daa2621ed7`；重新写入 U 盘并校验 SHA256。VirtualBox 临时测试 VM（raw VMDK 挂载 U 盘，VMSVGA + 3D，BIOS）实测：
   - Ventoy 中文菜单 →「qianyu OS 1.0.0（安装 / 试用）」→ `Boot in normal mode` → 正常进入 qianyu Live 桌面（回收站 / 浏览器 / 文件管理器 / 终端 / 安装 qianyu）；
   - Ventoy 中文菜单 →「微PE工具箱 64位 V2.3（电脑维护 PE）」→ `Boot in normal mode` → 正常进入微PE桌面（此电脑 / 微PE小助手 / DiskGenius / CGI 备份还原等）。
4. **文档与同步**：更新 `README.md`、`docs/qianyu-1.0.0-发布说明.md`、`docs/LFS-progress.md` 与仓库对应文件，同步至 Gitee / GitHub。

### 阶段 13（2026-12-30 第十七轮）：修复安装黑屏 / 仅鼠标与安装器致命缺陷 ✅

1. **安装器实测缺陷定位**：
   - 在临时 VirtualBox 测试机（4 核 / 4 GB / VMSVGA + 3D，BIOS）中挂载 20 GiB 空白 VDI 运行 `qianyu-install --cli --disk /dev/sda --yes`，安装进行到 20%「正在写入 UEFI 启动分区」时报 `读取 /opt/qianyu-live/esp.img 失败: No such file or directory (os error 2)`。原因是 `scripts/lfs-live-init` 只绑定了 `/opt/qianyu-live/rootfs` 与 `/opt/qianyu-live/cdrom`，没有把光盘上的 `qianyu/esp.img` 暴露为 `/opt/qianyu-live/esp.img`；此时目标盘 GPT/EFI 分区已被改写，属于必须修复的破坏性失败。
   - 补上 ESP 镜像后安装可到 100%，但移除 ISO 从硬盘启动时出现 `Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)`。原因是安装器写入的 GRUB `grub.cfg` 使用 `root=UUID=...`，而本系统未给安装态生成 initramfs，内核自身无法解析 `root=UUID=`。
2. **黑屏仅鼠标的防护与兜底**：
   - 原 `qianyu-session` 直接 `exec labwc`，若实体机 GPU 的 GLES2 渲染异常、只显示 labwc 硬件光标而桌面壳表面未呈现，就会停在“黑屏 + 仅鼠标”；`qianyu-desktop` 退出后也没有重启机制。
   - 修改 `desktop/qianyu-desktop/src/main.rs`：桌面壳首帧提交时通过 `wl_surface.frame` 申请回调，合成器真正呈现后写入 `/run/qianyu-desktop-ready` 并记录 `桌面首帧已显示`。
   - 修改 `system-files/usr/bin/qianyu-session`：先以 `WLR_RENDERER=gles2` 启动 labwc，最多等待 20 秒检查就绪标记；若未就绪（或 labwc 提前退出），自动终止本次会话并切换到 `WLR_RENDERER=pixman` 纯软件渲染重试；同时等待 `/dev/dri/card0` 最多 10 秒。
   - 修改 `system-files/etc/xdg/labwc/autostart`：`qianyu-desktop` 改为守护循环，异常退出后 2 秒自动重启；Wayland 会话结束、套接字消失后自动停止重试。
3. **修复落地**：
   - `scripts/lfs-live-init` 在绑定光盘后执行 `: > /newroot/opt/qianyu-live/esp.img`，并 `mount -o bind /cdrom/qianyu/esp.img /newroot/opt/qianyu-live/esp.img`（失败则用 busybox `cp` 回退）。
   - `desktop/qianyu-install/src/main.rs` 增加 ESP 路径回退（`/opt/qianyu-live/cdrom/qianyu/esp.img`）；写入硬盘的 GRUB 启动参数改用 `blkid -s PARTUUID` 获取的分区 `PARTUUID`，并加 `rootwait`，避免 Live U 盘与内置盘设备名变化导致找不到根分区；`/etc/fstab` 仍用文件系统 UUID。
   - 重新编译 `qianyu-desktop`（507 KB）与 `qianyu-install`（539 KB），完整重建 SquashFS 与最终 ISO。
4. **验证结果**：重建 ISO `vm/qianyu/qianyu-1.0.0-amd64.iso`（3,691,972,608 字节，约 3.44 GiB），SHA256 `2d26c033f8a1996218e0c7322efd026265749b7d0591dd7f95928219eb40a180`。在全新 20 GiB 空白 VDI 上实测：
   - Live 启动进入桌面（回收站 / 浏览器 / 文件管理器 / 终端 / 安装 qianyu）；
   - 检查 `/opt/qianyu-live/esp.img` 存在（67,108,864 字节），`qianyu-install --cli --disk /dev/sda --yes` 从 5% 顺利到 100% `QIANYU_INSTALL_OK`；
   - 移除 ISO 从硬盘启动：BIOS 与 UEFI 两种模式均正常进入安装态桌面（4 个图标），无内核 panic、无黑屏仅鼠标；`/run/qianyu-desktop-ready` 存在，`qianyu-desktop` 首帧呈现检测生效（截图 `vm/shots/final2-live.png`、`final2-install3.png`、`final2-installed.png`、`final2-installed-uefi.png`、`final2-logs.png`）。
5. **清理与同步**：删除临时测试机 `qianyu-diag` 与两张测试 VDI；更新 `README.md`、`docs/qianyu-1.0.0-发布说明.md`、`docs/LFS-progress.md` 并同步至 Gitee / GitHub；U 盘当前未插入 qianyu ISO 文件，需将新版 ISO 复制到 U 盘数据区根目录（Ventoy 的 normal mode）。
