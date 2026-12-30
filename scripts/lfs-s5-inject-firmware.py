#!/usr/bin/env python3
"""qianyu LFS 阶段 5：注入全量硬件固件（linux-firmware）

用法（WSL root）：python3 scripts/lfs-s5-inject-firmware.py
  - 从 USTC/Debian 镜像下载 firmware-nonfree 20261124-1 全量二进制包并解包到 /root/qianyu-lfs/fw/
  - 叠加 20250410-2 旧包、wireless-regdb 与 linux-firmware 2024/2023 归档，补齐 6.8 内核仍会请求的旧版/API 86 固件
  - 最终安装到 LFS 的 /usr/lib/firmware（/lib -> usr/lib）
  - 内核当前未启用 CONFIG_FW_LOADER_COMPRESS，因此如遇 .xz/.zst 会自动解压
  - 只修改 /root/qianyu-lfs/{fw,lfs/usr/lib/firmware}，不触碰其它目录
"""
import lzma, os, re, shutil, subprocess, sys, urllib.request

ROOT = "/root/qianyu-lfs"
FW_WORK = f"{ROOT}/fw"
LFS_FW = f"{ROOT}/lfs/usr/lib/firmware"
MODDIR = f"{ROOT}/lfs/usr/lib/modules/6.8.12-qianyu"

NONFREE = "https://mirrors.ustc.edu.cn/debian/pool/non-free-firmware/f/firmware-nonfree/"
MAIN = "https://mirrors.ustc.edu.cn/debian/pool/main/"
VER = "20261124-1"
PKGS = [
    "firmware-amd-graphics", "firmware-atheros", "firmware-bnx2", "firmware-bnx2x",
    "firmware-brcm80211", "firmware-cavium", "firmware-cirrus", "firmware-intel-graphics",
    "firmware-intel-misc", "firmware-intel-sound", "firmware-ipw2x00", "firmware-ivtv",
    "firmware-iwlwifi", "firmware-libertas", "firmware-linux", "firmware-linux-nonfree",
    "firmware-marvell-prestera", "firmware-mediatek", "firmware-misc-nonfree",
    "firmware-myricom", "firmware-netronome", "firmware-netxen", "firmware-nvidia-graphics",
    "firmware-qcom-soc", "firmware-qlogic", "firmware-realtek", "firmware-samsung",
    "firmware-siano", "firmware-ti-connectivity",
]
OLD_VER = "20250410-2"
OLD_PKGS = [
    "firmware-amd-graphics", "firmware-atheros", "firmware-brcm80211", "firmware-iwlwifi",
    "firmware-misc-nonfree", "firmware-realtek", "firmware-libertas", "firmware-mediatek",
    "firmware-qcom-soc", "firmware-bnx2x", "firmware-intel-graphics", "firmware-intel-misc",
]
MAIN_PKGS = [
    ("wireless-regdb_2026.09.03-1_all.deb", MAIN + "w/wireless-regdb/wireless-regdb_2026.09.03-1_all.deb"),
    ("firmware-linux-free_20241210-3_all.deb", MAIN + "f/firmware-free/firmware-linux-free_20241210-3_all.deb"),
]
UPSTREAM = [
    ("linux-firmware-20240513.tar.xz",
     "https://mirrors.edge.kernel.org/pub/linux/kernel/firmware/linux-firmware-20240513.tar.xz"),
    ("linux-firmware-20230210.tar.xz",
     "https://mirrors.edge.kernel.org/pub/linux/kernel/firmware/linux-firmware-20230210.tar.xz"),
]


def fetch(url, dst):
    if os.path.exists(dst) and os.path.getsize(dst) > 1024:
        print("cached", os.path.basename(dst), flush=True)
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    print("download", url, flush=True)
    r = subprocess.run(["curl", "-fLsS", "--retry", "5", "--retry-all-errors", "-m", "1200",
                        "-o", dst + ".part", url])
    if r.returncode != 0:
        sys.exit(f"下载失败: {url}")
    os.replace(dst + ".part", dst)


def deb_valid(path):
    if not path.endswith(".deb") or not os.path.exists(path) or os.path.getsize(path) < 1024:
        return False
    r = subprocess.run(["dpkg-deb", "--fsys-tarfile", path],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return r.returncode == 0


def extract_deb(deb, dst):
    r = subprocess.run(["dpkg-deb", "-x", deb, dst], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"解包失败 {deb}: {r.stderr}")


def tree_firmware(root):
    for base in ("usr/lib/firmware", "lib/firmware"):
        p = os.path.join(root, base)
        if os.path.isdir(p):
            return p
    return None


def merge_missing(src, dst):
    added = 0
    for dp, dns, fns in os.walk(src):
        rel = os.path.relpath(dp, src)
        out_dir = dst if rel == "." else os.path.join(dst, rel)
        os.makedirs(out_dir, exist_ok=True)
        for fn in fns:
            p = os.path.join(dp, fn)
            q = os.path.join(out_dir, fn)
            if os.path.lexists(q):
                continue
            if os.path.islink(p):
                target = os.readlink(p)
                resolved = os.path.normpath(os.path.join(dp, target))
                if os.path.exists(resolved):
                    shutil.copy2(os.path.realpath(p), q)
                    added += 1
            else:
                shutil.copy2(p, q)
                added += 1
    return added


def decompress_all(fw):
    n = 0
    for dp, dns, fns in os.walk(fw):
        for fn in list(fns):
            p = os.path.join(dp, fn)
            if os.path.islink(p):
                continue
            if fn.endswith(".xz"):
                out = p[:-3]
            elif fn.endswith(".zst"):
                out = p[:-4]
            else:
                continue
            if os.path.exists(out):
                os.unlink(p)
                continue
            if fn.endswith(".xz"):
                with lzma.open(p, "rb") as fi, open(out + ".tmp", "wb") as fo:
                    shutil.copyfileobj(fi, fo)
            else:
                r = subprocess.run(["zstd", "-d", "-q", "-f", "-o", out + ".tmp", p])
                if r.returncode != 0:
                    sys.exit(f"zstd 解压失败: {p}")
            os.chmod(out + ".tmp", 0o644)
            os.replace(out + ".tmp", out)
            os.unlink(p)
            n += 1
    print("decompressed compressed firmware:", n)


def main():
    if os.geteuid() != 0:
        sys.exit("请用 root 运行")
    os.makedirs(f"{FW_WORK}/debs", exist_ok=True)
    for pkg in PKGS:
        dst = f"{FW_WORK}/debs/{pkg}_{VER}_all.deb"
        fetch(NONFREE + os.path.basename(dst), dst)
        if not deb_valid(dst):
            os.unlink(dst)
            fetch(NONFREE + os.path.basename(dst), dst)
            if not deb_valid(dst):
                sys.exit(f"固件包损坏: {dst}")

    stage = f"{FW_WORK}/root"
    shutil.rmtree(stage, ignore_errors=True)
    os.makedirs(stage)
    for pkg in PKGS:
        extract_deb(f"{FW_WORK}/debs/{pkg}_{VER}_all.deb", stage)
    fw = tree_firmware(stage)
    decompress_all(fw)
    shutil.rmtree(LFS_FW, ignore_errors=True)
    shutil.copytree(fw, LFS_FW, symlinks=True)

    # 旧版固件补齐（6.8 内核仍列出但 2026 包已移除的旧硬件）
    old_root = f"{FW_WORK}/root-old"
    if os.path.exists(old_root):
        shutil.rmtree(old_root)
    os.makedirs(old_root)
    for pkg in OLD_PKGS:
        dst = f"{FW_WORK}/debs-old/{pkg}_{OLD_VER}_all.deb"
        fetch(NONFREE + os.path.basename(dst), dst)
        if deb_valid(dst):
            extract_deb(dst, old_root)
        else:
            print("WARN 跳过旧包", dst)
    old_fw = tree_firmware(old_root)
    if old_fw:
        print("merged old firmware:", merge_missing(old_fw, LFS_FW))

    # wireless-regdb（regulatory.db）与 firmware-linux-free（旧 USB/AV 固件）
    main_root = f"{FW_WORK}/root-main"
    if os.path.exists(main_root):
        shutil.rmtree(main_root)
    os.makedirs(main_root)
    for fn, url in MAIN_PKGS:
        dst = f"{FW_WORK}/debs-main/{fn}"
        fetch(url, dst)
        if deb_valid(dst):
            extract_deb(dst, main_root)
    main_fw = tree_firmware(main_root)
    if main_fw:
        print("merged main firmware:", merge_missing(main_fw, LFS_FW))

    # 上游 2024/2023 归档补 API 86 iwlwifi 等内核 6.8 仍需要的文件
    for fn, url in UPSTREAM:
        arc = f"{FW_WORK}/{fn}"
        fetch(url, arc)
        up_dir = f"{FW_WORK}/upstream-{fn.split('-')[-1].replace('.tar.xz', '')}"
        if not os.path.isdir(up_dir):
            os.makedirs(up_dir)
            subprocess.run(["tar", "-xJf", arc, "-C", up_dir], check=True)
        sub = os.path.join(up_dir, fn.replace(".tar.xz", ""))
        if os.path.isdir(sub):
            print(f"merged upstream {fn}:", merge_missing(sub, LFS_FW))

    # regulatory.db 符号链接 + 清理 Debian license 断链
    for src, dst in [("regulatory.db-debian", "regulatory.db"),
                     ("regulatory.db.p7s-debian", "regulatory.db.p7s")]:
        p = os.path.join(LFS_FW, dst)
        if os.path.lexists(p):
            os.unlink(p)
        os.symlink(src, p)
    lic = os.path.join(LFS_FW, "ipw2x00.LICENSE")
    if os.path.islink(lic) and not os.path.exists(lic):
        os.unlink(lic)
    subprocess.run(["chown", "-R", "root:root", LFS_FW], check=True)

    # 统计与模块固件覆盖报告
    nf = nl = sz = 0
    for dp, dns, fns in os.walk(LFS_FW):
        for fn in fns:
            p = os.path.join(dp, fn)
            if os.path.islink(p):
                nl += 1
            else:
                nf += 1
                sz += os.path.getsize(p)
    print(f"installed firmware: files={nf} symlinks={nl} size={sz/1048576:.1f} MiB")
    req = set()
    for dp, dns, fns in os.walk(MODDIR):
        for fn in fns:
            if not fn.endswith(".ko"):
                continue
            r = subprocess.run(["modinfo", "-F", "firmware", os.path.join(dp, fn)],
                               capture_output=True, text=True)
            for line in r.stdout.splitlines():
                line = line.strip()
                if line and "*" not in line and line != "fw.ram.bin":
                    req.add(line)
    miss = sorted(x for x in req if not os.path.exists(os.path.join(LFS_FW, x)))
    print(f"module firmware names: required={len(req)} missing={len(miss)}")
    for x in miss[:20]:
        print("  optional/not-shipped:", x)


if __name__ == "__main__":
    main()