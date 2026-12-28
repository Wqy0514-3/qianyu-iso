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
- `scripts/lfs-s4-ch9-inner.sh`（17:57 执行 ✅）：默认 DHCP 网络（`/etc/systemd/network/10-qianyu-dhcp.network`，启用 networkd/resolved；关闭 timesyncd 不对外发数据）、hostname `qianyu`、`/etc/hosts`、`Asia/Shanghai` + UTC 硬件时钟、`zh_CN.UTF-8` 默认中文、`/etc/profile`（加载 `/etc/qianyu/env.d/*.sh` 与 `~/.qianyu/env.sh` 环境变量）、inputrc、shells、tmpfiles.d、coredump MaxUse=5G、USB 模块顺序；`/etc/os-release`、`/etc/lsb-release`、`/etc/issue`、`/etc/motd`、`/etc/qianyu-release` 全部写入 qianyu 1.0.0 + 蒙阴乾羽网络科技有限公司（不出现 Ubuntu/LFS）
- `scripts/lfs-s4-k10-inner.sh`（18:00–18:22 ✅）：内核 **6.8.12-qianyu**（`CONFIG_LOCALVERSION="-qianyu"`），x86_64 defconfig 为底 + 我们追加：ext4/vfat/iso9660/squashfs/overlay/erofs/fuse 内置，AHCI/NVMe/VirtIO 块设备内置，virtio-gpu/bochs/vboxvideo/i915/amdgpu/nouveau，virtio-net/e1000/r8169，WiFi（iwlwifi/rtw88/rtw89/mt76/ath/rtl8xxxu/brcmfmac/mwifiex），蓝牙（btusb/hciuart），触摸板（hid-multitouch/i2c-hid），USB（xHCI/EHCI/存储/打印机/摄像头/声卡/串口），声卡（HDA 全套+USB），打印（USB_PRINTER、PARPORT+PRINTER），cgroups/namespaces/seccomp/PSI 与 **Android Binder（binder,hwbinder,vndbinder）+ binderfs**（Waydroid 用）。产出 `/boot/vmlinuz-6.8.12-qianyu`（10.6 MB）、`/boot/config-6.8.12-qianyu`、`/boot/System.map-6.8.12-qianyu`、`/usr/lib/modules/6.8.12-qianyu`（89 MB，depmod 完成）
- `scripts/lfs-s4-k10b-inner.sh`（18:30–18:54 ✅）：关闭 `X86_VERBOSE_BOOTUP/EARLY_PRINTK` 重编，开机不再刷内核解压日志，只显示 qianyu
- `scripts/lfs-autologin.sh`：root 无密码（shadow 留空）、`getty@tty1` 自动登录（`--autologin root --noclear`）、`/root/.bash_profile` 欢迎横幅（VGA 文本模式无汉字字体时用简洁 ASCII 横幅，fbcon+中文字体就绪后自动显示中文）
- `system-files/`（已同步进 `$LFS`）：`/usr/bin/qianyu` 工具箱（version/status/doctor/env/module/pkg/apk/exe）、`qianyu-help`、`qianyu-status`、`/usr/share/qianyu/docs/01-系统介绍.md`、`02-使用教程.md`、`03-Agent开发指南.md`、`/etc/qianyu/modules/`（README + 9 个规划模块占位 meta）
- `scripts/lfs-image-build.sh`：生成可启动磁盘镜像 `/root/qianyu-lfs/images/qianyu-1.0.0.raw`（16G 稀疏，实占 3.3G；MBR + ext4 单分区 + GRUB 2.12 BIOS，`grub.cfg` 仅一个菜单项 `qianyu 1.0.0`，root=/dev/sda1）；经 `VBoxManage convertfromraw` 转为 `vm/qianyu/qianyu-disk.vdi` 并挂到已有 VirtualBox 虚拟机 `qianyu`（SATA0、6144MB 内存、VMSVGA），启动验证 ✅：无内核刷屏 → 自动登录 → 欢迎横幅 → 提示符 `root@qianyu:~#`，`systemctl is-system-running` = running，`uname -r` = `6.8.12-qianyu`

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
- 阶段 4（Qt + KDE 全栈）耗时最长，跨多轮会话