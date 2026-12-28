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

## 下一轮（阶段 4：第 8 章最终系统，分批进行）
按 LFS 12.2 systemd 第 8 章从 chroot 内构建全部最终包（man-pages、glibc 终版、zlib/xz/zstd、binutils/gcc 终版、openssl、python、systemd、dbus、kmod、util-linux、e2fsprogs 等约 70 包，分成 3–4 批跑）；随后第 9 章 systemd 配置、第 10 章内核 6.8.12（+binder/驱动/去 Ubuntu 字样）+ GRUB + fstab。之后进入阶段 5：qianyu 定制（Qt/KDE、双主题、Rust 工具、全中文、开源软件页）。

## 关键风险
- ~~USTC 下载速度偏慢~~ 已由橘子加速器 TUN + 分片并行解决（大文件用 `curl -r` 8 路分片）
- 加速器节点偶发抖动，下载失败需重试；编译阶段不依赖外网，仅阶段 3/4 拉取部分源码时需要
- 阶段 4（Qt + KDE 全栈）耗时最长，跨多轮会话