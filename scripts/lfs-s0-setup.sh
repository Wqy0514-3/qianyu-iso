#!/bin/bash
# qianyu LFS 阶段0：修复 WSL 构建机 apt（IPv4+USTC 源）→ 安装宿主依赖 → 下载 LFS 12.2 源码清单与内核 6.8 源码
set -u
LOG=/root/qianyu-lfs/logs/s0-setup.log
S=/root/qianyu-lfs/sources
P=/root/qianyu-lfs/patch
mkdir -p "$S" "$P" /root/qianyu-lfs/logs /root/qianyu-lfs/build /root/qianyu-lfs/tools /root/qianyu-lfs/bin
exec > >(tee -a "$LOG") 2>&1
echo "[$(date +%T)] == stage0 start"

echo "[$(date +%T)] == fix apt sources (USTC + IPv4)"
cp -n /etc/apt/sources.list /etc/apt/sources.list.bak.qianyu 2>/dev/null || true
cat > /etc/apt/sources.list <<'EOF'
deb https://mirrors.ustc.edu.cn/debian/ trixie main contrib non-free non-free-firmware
deb https://mirrors.ustc.edu.cn/debian/ trixie-updates main contrib non-free non-free-firmware
deb https://mirrors.ustc.edu.cn/debian-security/ trixie-security main contrib non-free non-free-firmware
EOF
rm -f /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
apt-get -o Acquire::ForceIPv4=true -o Acquire::https::Timeout=15 update >/dev/null 2>&1
echo "apt update rc=$?"

echo "[$(date +%T)] == install host build deps"
DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::ForceIPv4=true -y --no-install-recommends install \
  gawk m4 bison texinfo python3 flex g++ gperf curl git xz-utils bzip2 ca-certificates rustc cargo >/tmp/apt-deps.log 2>&1
echo "apt install rc=$? ($(tail -1 /tmp/apt-deps.log))"

echo "[$(date +%T)] == fetch LFS 12.2 wget-list"
wget -q -O "$S/wget-list" https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/wget-list || wget -q -O "$S/wget-list" https://www.linuxfromscratch.org/lfs/downloads/12.2/wget-list-systemd || true
wc -l "$S/wget-list" 2>/dev/null
sed -e 's#https\?://[^/]*/[^ ]*/lfs-packages/12\.2/#https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/#' -e 's#https\?://[^/]*/lfs/[^ ]*/12\.2/#https://mirrors.ustc.edu.cn/lfs/lfs-packages/12.2/#' "$S/wget-list" > "$S/wget-list.ustc" 2>/dev/null || true
head -2 "$S/wget-list.ustc" 2>/dev/null

echo "[$(date +%T)] == download LFS sources (parallel 4)"
( cd "$S" && wget -c -q -T 30 -t 3 -i wget-list.ustc 2>"$S/dl.err" ) &
D1=$!
echo "[$(date +%T)] == fetch kernel 6.8 latest"
K=$(wget -q -T 15 -O - https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/ | grep -o 'linux-6\.8\.[0-9]*\.tar\.xz' | sort -V | tail -1)
echo "kernel picked: $K"
[ -n "$K" ] && wget -c -q -T 30 -t 3 -P "$S" "https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v6.x/$K"
ls -la "$S"/linux-6.8*.tar.xz 2>/dev/null
wait $D1
echo "[$(date +%T)] == LFS sources: $(ls "$S"/*.tar.* 2>/dev/null | wc -l) tarballs, size $(du -sh "$S" | cut -f1)"
echo "[$(date +%T)] == stage0 done"