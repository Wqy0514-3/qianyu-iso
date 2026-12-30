// qianyu-install — qianyu OS 1.0.0 硬盘安装器（纯 Rust + 自研 qianyu-ui，零外部 crate）
// 用法：
//   qianyu-install                                  中文图形界面
//   qianyu-install --list-disks                     列出候选磁盘
//   qianyu-install --cli --disk /dev/sda --yes      命令行安装（会自动清空所选磁盘）
//   qianyu-install --preview <目录>                 渲染界面预览 PNG（开发验证用）
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs::{self, File, OpenOptions};
use std::io::{Read, Seek, SeekFrom, Write};
use std::os::unix::fs::FileTypeExt;
use std::os::unix::io::AsRawFd;
use std::path::Path;
use std::process::Command;
use std::sync::{Arc, Mutex};
use std::time::Duration;

const BG: u32 = PAPER;
const WIN_W: i32 = 640;
const WIN_H: i32 = 580;
const MNT: &str = "/mnt/qianyu-install";
const LIVE_ROOT: &str = "/opt/qianyu-live/rootfs";
const LIVE_ESP: &str = "/opt/qianyu-live/esp.img";
const SECTOR: u64 = 512;
const MIN_DISK: u64 = 12 * 1024 * 1024 * 1024;
const P1_START: u64 = 2048;
const P1_LEN: u64 = 2048; // 1 MiB BIOS boot
const P2_START: u64 = 4096;
const P2_LEN: u64 = 131072; // 64 MiB EFI System Partition
const P3_START: u64 = 135168;

fn safe_path() -> String {
    "/usr/sbin:/usr/bin:/sbin:/bin:/usr/local/bin".to_string()
}

fn sh_out(cmd: &str) -> Result<String, String> {
    let out = Command::new("/bin/sh")
        .arg("-c")
        .arg(cmd)
        .env("PATH", safe_path())
        .env("LC_ALL", "C.UTF-8")
        .output()
        .map_err(|e| format!("无法执行命令：{}", e))?;
    if !out.status.success() {
        let err = String::from_utf8_lossy(&out.stderr).trim().to_string();
        return Err(format!("命令执行失败：{}", if err.is_empty() { cmd.to_string() } else { err }));
    }
    Ok(String::from_utf8_lossy(&out.stdout).trim().to_string())
}

fn run_cmd(prog: &str, args: &[&str]) -> Result<(), String> {
    let out = Command::new(prog)
        .args(args)
        .env("PATH", safe_path())
        .env("LC_ALL", "C.UTF-8")
        .output()
        .map_err(|e| format!("无法执行 {}：{}", prog, e))?;
    if !out.status.success() {
        let err = String::from_utf8_lossy(&out.stderr).trim().to_string();
        let out_s = String::from_utf8_lossy(&out.stdout).trim().to_string();
        return Err(format!("{} 失败：{}", prog, if !err.is_empty() { err } else { out_s }));
    }
    Ok(())
}

#[derive(Clone)]
struct Disk {
    dev: String,
    name: String,
    size: u64,
    model: String,
    mounted: bool,
}

fn human_size(n: u64) -> String {
    let gib = n as f64 / 1024.0 / 1024.0 / 1024.0;
    if gib >= 1.0 {
        format!("{:.1} GiB", gib)
    } else {
        format!("{} MiB", n / 1024 / 1024)
    }
}

fn is_disk_mounted(name: &str) -> bool {
    let needle = format!("/dev/{}", name);
    if let Ok(txt) = fs::read_to_string("/proc/mounts") {
        for line in txt.lines() {
            let mut it = line.split_whitespace();
            let src = it.next().unwrap_or("");
            if src == needle || src.starts_with(&format!("{}p", needle)) || src.starts_with(&needle) {
                return true;
            }
        }
    }
    false
}

fn list_disks() -> Vec<Disk> {
    let mut out = Vec::new();
    let Ok(rd) = fs::read_dir("/sys/block") else { return out };
    for e in rd.flatten() {
        let name = e.file_name().to_string_lossy().to_string();
        if name.starts_with("loop")
            || name.starts_with("ram")
            || name.starts_with("sr")
            || name.starts_with("fd")
            || name.starts_with("zram")
            || name.starts_with("dm-")
            || name.starts_with("md")
            || name.starts_with("nbd")
        {
            continue;
        }
        let base = format!("/sys/block/{}", name);
        let size_sectors: u64 = fs::read_to_string(format!("{}/size", base))
            .ok()
            .and_then(|s| s.trim().parse().ok())
            .unwrap_or(0);
        let size = size_sectors.saturating_mul(SECTOR);
        if size == 0 {
            continue;
        }
        let model = fs::read_to_string(format!("{}/device/model", base))
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| if name.starts_with("nvme") { "NVMe 固态硬盘".to_string() } else { "磁盘设备".to_string() });
        out.push(Disk {
            dev: format!("/dev/{}", name),
            name: name.clone(),
            size,
            model,
            mounted: is_disk_mounted(&name),
        });
    }
    out.sort_by(|a, b| a.dev.cmp(&b.dev));
    out
}

fn part_path(dev: &str, n: u32) -> String {
    let base = dev.rsplit('/').next().unwrap_or(dev);
    if base.chars().last().map(|c| c.is_ascii_digit()).unwrap_or(false) {
        format!("{}p{}", dev, n)
    } else {
        format!("{}{}", dev, n)
    }
}

fn crc32(data: &[u8]) -> u32 {
    let mut crc: u32 = 0xFFFF_FFFF;
    for &b in data {
        crc ^= b as u32;
        for _ in 0..8 {
            crc = if crc & 1 != 0 { (crc >> 1) ^ 0xEDB8_8320 } else { crc >> 1 };
        }
    }
    !crc
}

fn random_guid() -> [u8; 16] {
    let mut g = [0u8; 16];
    if let Ok(mut f) = File::open("/dev/urandom") {
        let _ = f.read_exact(&mut g);
    }
    if g.iter().all(|&x| x == 0) {
        let t = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map(|d| d.as_nanos() as u64)
            .unwrap_or(0x51A7_2026);
        g[..8].copy_from_slice(&t.to_le_bytes());
        g[8..16].copy_from_slice(&(!t).to_le_bytes());
    }
    g[7] = (g[7] & 0x0f) | 0x40;
    g[8] = (g[8] & 0x3f) | 0x80;
    g
}

fn put_entry(entries: &mut [u8], idx: usize, type_guid: &[u8; 16], uniq: &[u8; 16], first: u64, last: u64, name: &str) {
    let o = idx * 128;
    entries[o..o + 16].copy_from_slice(type_guid);
    entries[o + 16..o + 32].copy_from_slice(uniq);
    entries[o + 32..o + 40].copy_from_slice(&first.to_le_bytes());
    entries[o + 40..o + 48].copy_from_slice(&last.to_le_bytes());
    entries[o + 48..o + 56].copy_from_slice(&0u64.to_le_bytes());
    for (i, u) in name.encode_utf16().take(36).enumerate() {
        let b = u.to_le_bytes();
        entries[o + 56 + i * 2] = b[0];
        entries[o + 56 + i * 2 + 1] = b[1];
    }
}

fn build_gpt_header(cur: u64, other: u64, entries_lba: u64, last_usable: u64, disk_guid: &[u8; 16], entries_crc: u32) -> [u8; 512] {
    let mut h = [0u8; 512];
    h[0..8].copy_from_slice(b"EFI PART");
    h[8..12].copy_from_slice(&0x0001_0000u32.to_le_bytes());
    h[12..16].copy_from_slice(&92u32.to_le_bytes());
    h[24..32].copy_from_slice(&cur.to_le_bytes());
    h[32..40].copy_from_slice(&other.to_le_bytes());
    h[40..48].copy_from_slice(&34u64.to_le_bytes());
    h[48..56].copy_from_slice(&last_usable.to_le_bytes());
    h[56..72].copy_from_slice(disk_guid);
    h[72..80].copy_from_slice(&entries_lba.to_le_bytes());
    h[80..84].copy_from_slice(&128u32.to_le_bytes());
    h[84..88].copy_from_slice(&128u32.to_le_bytes());
    h[88..92].copy_from_slice(&entries_crc.to_le_bytes());
    let hc = crc32(&h[0..92]);
    h[16..20].copy_from_slice(&hc.to_le_bytes());
    h
}

fn write_gpt(dev: &str, total_bytes: u64, cb: &dyn Fn(i32, &str)) -> Result<(u64, u64), String> {
    let total = total_bytes / SECTOR;
    if total <= P3_START + 64 {
        return Err("磁盘容量过小，无法安装。".to_string());
    }
    let last_usable = total - 34;
    let p1_last = P1_START + P1_LEN - 1;
    let p2_last = P2_START + P2_LEN - 1;
    let p3_last = last_usable;
    cb(12, "正在写入分区表（GPT）…");
    let bios_boot: [u8; 16] = [0x48, 0x61, 0x68, 0x21, 0x49, 0x64, 0x6f, 0x6e, 0x74, 0x4e, 0x65, 0x65, 0x64, 0x45, 0x46, 0x49];
    let esp_guid: [u8; 16] = [0x28, 0x73, 0x2a, 0xc1, 0x1d, 0xf8, 0xd2, 0x11, 0xba, 0x4b, 0x00, 0xa0, 0xc9, 0x3e, 0xc9, 0x3b];
    let linux_guid: [u8; 16] = [0xaf, 0x3d, 0xc6, 0x0f, 0x83, 0x84, 0x72, 0x47, 0x8e, 0x79, 0x3d, 0x69, 0xd8, 0x47, 0x7d, 0xe4];

    let mut entries = vec![0u8; 128 * 128];
    put_entry(&mut entries, 0, &bios_boot, &random_guid(), P1_START, p1_last, "BIOS boot");
    put_entry(&mut entries, 1, &esp_guid, &random_guid(), P2_START, p2_last, "EFI System");
    put_entry(&mut entries, 2, &linux_guid, &random_guid(), P3_START, p3_last, "qianyu-root");
    let entries_crc = crc32(&entries);
    let disk_guid = random_guid();

    let mut mbr = vec![0u8; 512];
    mbr[446] = 0x00;
    mbr[447] = 0x00;
    mbr[448] = 0x02;
    mbr[449] = 0x00;
    mbr[450] = 0xee;
    mbr[451] = 0xff;
    mbr[452] = 0xff;
    mbr[453] = 0xff;
    mbr[454..458].copy_from_slice(&1u32.to_le_bytes());
    let prot = (total - 1).min(0xFFFF_FFFF) as u32;
    mbr[458..462].copy_from_slice(&prot.to_le_bytes());
    mbr[510] = 0x55;
    mbr[511] = 0xaa;

    let primary = build_gpt_header(1, total - 1, 2, last_usable, &disk_guid, entries_crc);
    let backup = build_gpt_header(total - 1, 1, total - 33, last_usable, &disk_guid, entries_crc);

    let mut f = OpenOptions::new()
        .read(true)
        .write(true)
        .open(dev)
        .map_err(|e| format!("无法打开磁盘 {}：{}", dev, e))?;
    f.seek(SeekFrom::Start(0)).map_err(|e| e.to_string())?;
    f.write_all(&mbr).map_err(|e| e.to_string())?;
    f.seek(SeekFrom::Start(SECTOR)).map_err(|e| e.to_string())?;
    f.write_all(&primary).map_err(|e| e.to_string())?;
    f.seek(SeekFrom::Start(2 * SECTOR)).map_err(|e| e.to_string())?;
    f.write_all(&entries).map_err(|e| e.to_string())?;
    f.seek(SeekFrom::Start((total - 33) * SECTOR)).map_err(|e| e.to_string())?;
    f.write_all(&entries).map_err(|e| e.to_string())?;
    f.seek(SeekFrom::Start((total - 1) * SECTOR)).map_err(|e| e.to_string())?;
    f.write_all(&backup).map_err(|e| e.to_string())?;
    f.sync_all().map_err(|e| e.to_string())?;

    extern "C" {
        fn ioctl(fd: i32, request: u64, ...) -> i32;
    }
    unsafe {
        ioctl(f.as_raw_fd(), 0x125f);
    }
    let _ = Command::new("/usr/bin/udevadm").args(["settle", "--timeout=10"]).status();
    Ok((P2_START * SECTOR, P3_START))
}

fn wait_part(path: &str) -> Result<(), String> {
    for _ in 0..150 {
        if Path::new(path).exists() {
            return Ok(());
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    Err(format!("等待分区设备 {} 超时", path))
}

fn install_to_disk(disk: &Disk, cb: &dyn Fn(i32, &str)) -> Result<String, String> {
    if !Path::new(LIVE_ROOT).is_dir() {
        return Err("未找到 Live 系统根目录（/opt/qianyu-live/rootfs），请在 qianyu Live 环境中运行安装器。".to_string());
    }
    if disk.size < MIN_DISK {
        return Err(format!("磁盘容量不足：{}，至少需要 12 GiB。", human_size(disk.size)));
    }
    if disk.mounted || is_disk_mounted(&disk.name) {
        return Err(format!("磁盘 {} 存在已挂载的分区，请先卸载后再安装。", disk.dev));
    }
    let meta = fs::metadata(&disk.dev).map_err(|e| format!("无法访问磁盘 {}：{}", disk.dev, e))?;
    if !meta.file_type().is_block_device() {
        return Err(format!("{} 不是块设备。", disk.dev));
    }

    cb(5, "正在准备目标磁盘…");
    let (esp_offset, root_lba) = write_gpt(&disk.dev, disk.size, cb)?;

    // 写入预置 FAT32 ESP（含 UEFI 启动文件 BOOTX64.EFI）
    cb(20, "正在写入 UEFI 启动分区…");
    let esp_path = if Path::new(LIVE_ESP).exists() {
        LIVE_ESP
    } else {
        "/opt/qianyu-live/cdrom/qianyu/esp.img"
    };
    let esp = fs::read(esp_path).map_err(|e| format!("读取 {} 失败：{}", esp_path, e))?;
    if esp.len() as u64 > P2_LEN * SECTOR {
        return Err("EFI 启动镜像过大。".to_string());
    }
    {
        let mut f = OpenOptions::new().read(true).write(true).open(&disk.dev).map_err(|e| e.to_string())?;
        f.seek(SeekFrom::Start(esp_offset)).map_err(|e| e.to_string())?;
        f.write_all(&esp).map_err(|e| e.to_string())?;
        f.sync_all().map_err(|e| e.to_string())?;
    }

    let root_part = part_path(&disk.dev, 3);
    wait_part(&root_part).map_err(|e| format!("{}（根分区起始 LBA {}）", e, root_lba))?;
    cb(30, "正在创建根分区文件系统（ext4）…");
    run_cmd("/usr/sbin/mkfs.ext4", &["-F", "-L", "qianyu-root", "-m", "1", &root_part])?;

    let _ = fs::create_dir_all(MNT);
    run_cmd("/usr/bin/mount", &["-t", "ext4", &root_part, MNT])?;

    cb(42, "正在复制系统文件（约 9.4 GB，请稍候）…");
    let cp = Command::new("/bin/cp")
        .args(["-a", &format!("{}/.", LIVE_ROOT), MNT])
        .env("PATH", safe_path())
        .status()
        .map_err(|e| format!("复制系统文件失败：{}", e))?;
    if !cp.success() {
        let _ = run_cmd("/usr/bin/umount", &[MNT]);
        return Err("复制系统文件失败，请检查磁盘空间。".to_string());
    }
    cb(72, "正在写入系统启动配置…");

    let uuid = sh_out(&format!("/usr/sbin/blkid -s UUID -o value {}", root_part)).unwrap_or_default();
    // 内核在没有 initramfs 时不能解析 root=UUID=，但可直接解析 GPT 分区 PARTUUID，
    // 这样无论 Live U 盘是 sda 还是 sdb，重启后都能准确定位根分区。
    let partuuid = sh_out(&format!("/usr/sbin/blkid -s PARTUUID -o value {}", root_part)).unwrap_or_default();
    let kernel_root = if !partuuid.is_empty() { format!("PARTUUID={}", partuuid) } else { root_part.clone() };
    let fstab = format!(
        "# qianyu OS 1.0.0 根文件系统\n{} / ext4 defaults,noatime,errors=remount-ro 1 1\n",
        if uuid.is_empty() { format!("/dev/{}", disk.name) } else { format!("UUID={}", uuid) }
    );
    fs::write(format!("{}/etc/fstab", MNT), fstab).map_err(|e| format!("写入 fstab 失败：{}", e))?;
    let _ = fs::write(format!("{}/etc/mtab", MNT), b"");
    if !Path::new(&format!("{}/boot/grub/fonts/unicode.pf2", MNT)).exists() {
        if let Ok(font) = fs::read("/usr/share/grub/unicode.pf2") {
            let _ = fs::create_dir_all(format!("{}/boot/grub/fonts", MNT));
            let _ = fs::write(format!("{}/boot/grub/fonts/unicode.pf2", MNT), font);
        }
    }

    cb(78, "正在安装 BIOS 引导程序（GRUB）…");
    let _ = fs::create_dir_all(format!("{}/dev", MNT));
    let _ = fs::create_dir_all(format!("{}/proc", MNT));
    let _ = fs::create_dir_all(format!("{}/sys", MNT));
    let _ = fs::create_dir_all(format!("{}/run", MNT));
    run_cmd("/usr/bin/mount", &["--bind", "/dev", &format!("{}/dev", MNT)])?;
    run_cmd("/usr/bin/mount", &["-t", "proc", "proc", &format!("{}/proc", MNT)])?;
    run_cmd("/usr/bin/mount", &["-t", "sysfs", "sysfs", &format!("{}/sys", MNT)])?;
    run_cmd("/usr/bin/mount", &["-t", "tmpfs", "tmpfs", &format!("{}/run", MNT)])?;
    let chroot_bin = if Path::new("/usr/sbin/chroot").exists() { "/usr/sbin/chroot" } else { "/usr/bin/chroot" };
    let grub_res = run_cmd(
        chroot_bin,
        &[MNT, "/usr/bin/env", "-i", "HOME=/root", "PATH=/usr/bin:/usr/sbin", "/usr/sbin/grub-install", "--target=i386-pc", "--boot-directory=/boot", &disk.dev],
    );
    let _ = run_cmd("/usr/bin/umount", &[&format!("{}/run", MNT)]);
    let _ = run_cmd("/usr/bin/umount", &[&format!("{}/sys", MNT)]);
    let _ = run_cmd("/usr/bin/umount", &[&format!("{}/proc", MNT)]);
    let _ = run_cmd("/usr/bin/umount", &[&format!("{}/dev", MNT)]);
    grub_res?;

    let grub_cfg = format!(
        "set default=0\nset timeout=3\ninsmod part_gpt\ninsmod ext2\ninsmod all_video\ninsmod gfxterm\nloadfont unicode\nterminal_output gfxterm\nset gfxmode=1024x768,800x600,auto\nset color_normal=white/black\nset color_highlight=black/light-gray\n\nmenuentry \"qianyu OS 1.0.0\" {{\n    linux /boot/vmlinuz-6.8.12-qianyu root={} rootwait ro quiet loglevel=3\n}}\n",
        kernel_root
    );
    fs::create_dir_all(format!("{}/boot/grub", MNT)).map_err(|e| e.to_string())?;
    fs::write(format!("{}/boot/grub/grub.cfg", MNT), grub_cfg).map_err(|e| format!("写入 GRUB 配置失败：{}", e))?;
    let _ = run_cmd("/usr/bin/sync", &[]);
    run_cmd("/usr/bin/umount", &[MNT])?;
    cb(100, "安装完成");
    Ok(format!(
        "qianyu OS 1.0.0 已安装到 {}（{}，BIOS + UEFI 双启动，根分区 {}，UUID={}）",
        disk.dev,
        human_size(disk.size),
        root_part,
        if uuid.is_empty() { "无" } else { &uuid }
    ))
}

// ───────────────────────── 图形界面 ─────────────────────────

#[derive(Clone, Default)]
struct Prog {
    pct: i32,
    msg: String,
    done: bool,
    ok: bool,
    detail: String,
}

struct View {
    disks: Vec<Disk>,
    sel: usize,
    state: u8, // 0 选择磁盘 4 确认 1 安装中 2 成功 3 失败
    prog: Prog,
    hover: i32, // 0 无 1 主按钮 2 次按钮 10+n 磁盘行
    result: String,
}

unsafe fn draw_install_icon(cr: *mut c_void, x: f64, y: f64, s: f64) {
    grad_rrect(cr, x, y, s, s, s * 0.30, 0xFFC4DA, 0xFF94BE);
    let p = s / 64.0;
    // 向下箭头 + 底座（表示安装到硬盘）
    let c = hx(0xFFFFFF, 0.98);
    fill_rrect(cr, x + 29.0 * p, y + 14.0 * p, 6.0 * p, 22.0 * p, 3.0 * p, c);
    cairo_new_path(cr);
    cairo_move_to(cr, x + 20.0 * p, y + 32.0 * p);
    cairo_line_to(cr, x + 32.0 * p, y + 44.0 * p);
    cairo_line_to(cr, x + 44.0 * p, y + 32.0 * p);
    cairo_close_path(cr);
    set_col(cr, c);
    cairo_fill(cr);
    fill_rrect(cr, x + 16.0 * p, y + 46.0 * p, 32.0 * p, 6.0 * p, 3.0 * p, c);
}

unsafe fn draw_button(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, label: &str, hover: bool, primary: bool, disabled: bool) {
    let bg = if disabled {
        hx(0xEADCE4, 1.0)
    } else if primary {
        if hover { hx(0xFF7FAE, 1.0) } else { hx(0xFF94BE, 1.0) }
    } else if hover {
        hx(0xFFE3EE, 1.0)
    } else {
        hx(0xFFFFFF, 0.92)
    };
    let r = h / 2.0;
    fill_rrect(cr, x, y, w, h, r, bg);
    if !primary && !disabled {
        stroke_rrect(cr, x, y, w, h, r, hx(PINK_LINE, 1.0), 1.0);
    }
    let tc = if disabled {
        hx(INK2, 0.55)
    } else if primary {
        hx(0xFFFFFF, 0.98)
    } else {
        hx(INK, 0.95)
    };
    text_c(cr, label, x + w / 2.0, y + h / 2.0 - 0.5, "Noto Sans CJK SC Medium 13px", tc);
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, v: &View, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 顶部信息卡
    fill_rrect(cr, 22.0, 62.0, wf - 44.0, 98.0, 20.0, hx(0xFFF3F8, 1.0));
    stroke_rrect(cr, 22.0, 62.0, wf - 44.0, 98.0, 20.0, hx(PINK_LINE, 0.9), 1.0);
    fill_circle(cr, 84.0, 111.0, 39.0, hx(0xFFE3EE, 0.9));
    draw_install_icon(cr, 58.0, 85.0, 52.0);
    text_l(cr, "安装 qianyu OS 1.0.0 到硬盘", 142.0, 90.0, "Noto Sans CJK SC Bold 19px", hx(INK, 1.0));
    text_l(cr, "蒙阴乾羽网络科技有限公司 · qy@qycn.cc · qy69.cn", 142.0, 117.0, "Noto Sans CJK SC 12px", hx(INK2, 0.95));
    text_l(cr, "从零自研发行版 · 内核 6.8.12-qianyu · 支持传统与新型启动（BIOS / UEFI）", 142.0, 140.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.82));

    let bar_x = 34.0;
    let bar_w = wf - 68.0;
    match v.state {
        0 => {
            text_l(cr, "选择要安装的目标磁盘", 34.0, 194.0, "Noto Sans CJK SC Bold 14px", hx(INK, 0.96));
            text_r(cr, &format!("共发现 {} 块磁盘", v.disks.len()), wf - 34.0, 194.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
            if v.disks.is_empty() {
                fill_rrect(cr, 34.0, 216.0, bar_w, 90.0, 16.0, hx(0xFFF1F6, 1.0));
                stroke_rrect(cr, 34.0, 216.0, bar_w, 90.0, 16.0, hx(PINK_LINE, 0.9), 1.0);
                text_c(cr, "未检测到可用磁盘", 34.0 + bar_w / 2.0, 250.0, "Noto Sans CJK SC Bold 13.5px", hx(INK, 0.9));
                text_c(cr, "请确认虚拟机已挂载虚拟硬盘，或实体机已连接 SATA / NVMe 硬盘", 34.0 + bar_w / 2.0, 278.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
            }
            for (i, d) in v.disks.iter().take(5).enumerate() {
                let y = 216.0 + i as f64 * 66.0;
                let sel = i == v.sel;
                let hov = v.hover == 10 + i as i32;
                let bg = if sel { hx(0xFFE3EE, 1.0) } else if hov { hx(0xFFF7FA, 1.0) } else { hx(0xFFFFFF, 0.94) };
                fill_rrect(cr, 34.0, y, bar_w, 58.0, 16.0, bg);
                stroke_rrect(cr, 34.0, y, bar_w, 58.0, 16.0, if sel { hx(0xFF94BE, 1.0) } else { hx(PINK_LINE, 0.85) }, if sel { 2.0 } else { 1.0 });
                fill_circle(cr, 58.0, y + 29.0, 10.0, hx(0xFFFFFF, 1.0));
                stroke_rrect(cr, 48.0, y + 19.0, 20.0, 20.0, 10.0, hx(0xFF94BE, 0.95), 1.8);
                if sel {
                    fill_circle(cr, 58.0, y + 29.0, 6.0, hx(0xFF7FAE, 1.0));
                }
                text_l(cr, &format!("{}  ·  {}", d.dev, human_size(d.size)), 82.0, y + 22.0, "Noto Sans CJK SC Bold 13.5px", hx(INK, 0.98));
                let mut sub = format!("{}", d.model);
                if d.mounted {
                    sub.push_str("  ·  已挂载，不可选择");
                }
                save(cr);
                clip_rect(cr, 82.0, y + 30.0, bar_w - 64.0, 24.0);
                text_l(cr, &sub, 82.0, y + 41.0, "Noto Sans CJK SC 11.5px", if d.mounted { hx(0xC2456E, 0.95) } else { hx(INK2, 0.88) });
                restore(cr);
                if sel {
                    text_r(cr, "已选择", wf - 48.0, y + 29.0, "Noto Sans CJK SC Medium 11.5px", hx(0xD65086, 0.95));
                }
            }
            let tip_y = hf - 108.0;
            fill_rrect(cr, bar_x, tip_y - 14.0, bar_w, 34.0, 17.0, hx(0xFFE1E8, 1.0));
            text_l(cr, "提示：安装将清空所选磁盘上的全部数据；系统支持 BIOS 与 UEFI 启动，默认无需密码。", bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC 11.5px", hx(0x9A4A6A, 0.95));
            let bh = 40.0;
            let by = hf - 58.0;
            let pw = 132.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            draw_button(cr, sx, by, sw, bh, "取消", v.hover == 2, false, false);
            draw_button(cr, px, by, pw, bh, "下一步", v.hover == 1, true, v.disks.is_empty());
        }
        4 => {
            let d = v.disks.get(v.sel);
            fill_rrect(cr, 34.0, 200.0, bar_w, 190.0, 20.0, hx(0xFFF3F8, 1.0));
            stroke_rrect(cr, 34.0, 200.0, bar_w, 190.0, 20.0, hx(0xF7B7CF, 0.95), 1.2);
            text_l(cr, "确认安装", 58.0, 236.0, "Noto Sans CJK SC Bold 16px", hx(INK, 1.0));
            if let Some(d) = d {
                text_l(cr, &format!("目标磁盘：{}  （{}）", d.dev, human_size(d.size)), 58.0, 270.0, "Noto Sans CJK SC Bold 13.5px", hx(INK, 0.96));
                text_l(cr, &format!("磁盘型号：{}", d.model), 58.0, 296.0, "Noto Sans CJK SC 12px", hx(INK2, 0.9));
            }
            text_l(cr, "即将清空所选磁盘的全部分区与数据，并安装 qianyu OS 1.0.0。", 58.0, 330.0, "Noto Sans CJK SC Bold 13px", hx(0xC2456E, 0.98));
            text_l(cr, "此操作不可恢复，请确认磁盘中没有需要保留的文件。安装约需 2–5 分钟。", 58.0, 356.0, "Noto Sans CJK SC 12px", hx(INK2, 0.92));
            let bh = 40.0;
            let by = hf - 58.0;
            let pw = 162.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            draw_button(cr, sx, by, sw, bh, "返回", v.hover == 2, false, false);
            draw_button(cr, px, by, pw, bh, "确认清空并安装", v.hover == 1, true, false);
        }
        1 => {
            let y = 218.0;
            fill_rrect(cr, 34.0, y, bar_w, 196.0, 20.0, hx(0xFFF3F8, 1.0));
            stroke_rrect(cr, 34.0, y, bar_w, 196.0, 20.0, hx(PINK_LINE, 0.9), 1.0);
            text_l(cr, "正在安装 qianyu OS 1.0.0", 58.0, y + 36.0, "Noto Sans CJK SC Bold 16px", hx(INK, 1.0));
            text_l(cr, &v.prog.msg, 58.0, y + 74.0, "Noto Sans CJK SC 12.5px", hx(INK2, 0.95));
            let bx = 58.0;
            let bw = wf - 116.0;
            let by = y + 108.0;
            fill_rrect(cr, bx, by, bw, 14.0, 7.0, hx(0xF3E4EC, 1.0));
            let frac = (v.prog.pct.clamp(0, 100) as f64) / 100.0;
            if frac > 0.0 {
                let fw = (bw * frac).max(14.0);
                grad_rrect(cr, bx, by, fw, 14.0, 7.0, 0xFFB3CF, 0xFF7FAE);
            }
            text_r(cr, &format!("{}%", v.prog.pct.clamp(0, 100)), wf - 58.0, by + 38.0, "Noto Sans CJK SC Bold 12px", hx(INK2, 0.95));
            text_l(cr, "请勿关闭电源或拔出磁盘。", bx, by + 38.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.8));
            let bh = 40.0;
            let by = hf - 58.0;
            let pw = 132.0;
            draw_button(cr, wf - 34.0 - pw, by, pw, bh, "正在安装…", false, true, true);
        }
        2 => {
            fill_rrect(cr, 34.0, 200.0, bar_w, 200.0, 20.0, hx(0xE9F9F1, 1.0));
            stroke_rrect(cr, 34.0, 200.0, bar_w, 200.0, 20.0, hx(0x9FDDC6, 0.95), 1.2);
            fill_circle(cr, 72.0, 240.0, 20.0, hx(0x7FD3B8, 1.0));
            text_c(cr, "✓", 72.0, 239.0, "Noto Sans CJK SC Bold 20px", hx(0xFFFFFF, 1.0));
            text_l(cr, "安装完成！", 104.0, 240.0, "Noto Sans CJK SC Bold 18px", hx(0x24735F, 1.0));
            let mut y = 282.0;
            for l in wrap_lines(cr, &v.result, "Noto Sans CJK SC 12.5px", bar_w - 72.0) {
                text_l(cr, &l, 54.0, y, "Noto Sans CJK SC 12.5px", hx(INK, 0.9));
                y += 23.0;
            }
            text_l(cr, "请重启电脑，并在 BIOS/UEFI 中选择从硬盘启动。", 54.0, 362.0, "Noto Sans CJK SC 12px", hx(INK2, 0.9));
            let bh = 40.0;
            let by = hf - 58.0;
            let pw = 132.0;
            draw_button(cr, wf - 34.0 - pw, by, pw, bh, "重启电脑", v.hover == 1, true, false);
        }
        _ => {
            fill_rrect(cr, 34.0, 200.0, bar_w, 190.0, 20.0, hx(0xFFE1E8, 1.0));
            stroke_rrect(cr, 34.0, 200.0, bar_w, 190.0, 20.0, hx(0xF4A3BC, 0.95), 1.2);
            text_l(cr, "安装失败", 58.0, 236.0, "Noto Sans CJK SC Bold 16px", hx(0xB53B64, 1.0));
            let detail = v.prog.detail.replace('\n', " ");
            let mut y = 270.0;
            for l in wrap_lines(cr, &detail, "Noto Sans CJK SC 12px", bar_w - 48.0).into_iter().take(4) {
                text_l(cr, &l, 58.0, y, "Noto Sans CJK SC 12px", hx(INK, 0.9));
                y += 22.0;
            }
            let bh = 40.0;
            let by = hf - 58.0;
            let pw = 110.0;
            draw_button(cr, wf - 34.0 - pw, by, pw, bh, "关闭", v.hover == 1, true, false);
        }
    }
}

fn row_rect(i: usize) -> (f64, f64, f64, f64) {
    (34.0, 216.0 + i as f64 * 66.0, WIN_W as f64 - 68.0, 58.0)
}

fn buttons(w: i32, h: i32, state: u8) -> ((f64, f64, f64, f64), Option<(f64, f64, f64, f64)>) {
    let wf = w as f64;
    let bh = 40.0;
    let by = h as f64 - 58.0;
    let (pw, sw) = match state {
        0 => (132.0, 96.0),
        4 => (162.0, 96.0),
        2 | 3 => (132.0, 0.0),
        _ => (132.0, 0.0),
    };
    let px = wf - 34.0 - pw;
    if sw > 0.0 {
        ((px, by, pw, bh), Some((px - 12.0 - sw, by, sw, bh)))
    } else {
        ((px, by, pw, bh), None)
    }
}

fn inside(r: (f64, f64, f64, f64), x: f64, y: f64) -> bool {
    x >= r.0 && x <= r.0 + r.2 && y >= r.1 && y <= r.1 + r.3
}

fn preview(dir: &str) -> i32 {
    let _ = fs::create_dir_all(dir);
    let disks = vec![
        Disk { dev: "/dev/sda".into(), name: "sda".into(), size: 40 * 1024 * 1024 * 1024, model: "VBOX HARDDISK".into(), mounted: false },
        Disk { dev: "/dev/nvme0n1".into(), name: "nvme0n1".into(), size: 512 * 1024 * 1024 * 1024, model: "Samsung SSD 980 500GB".into(), mounted: false },
    ];
    let cases: [(u8, &str, i32, &str); 4] = [
        (0, "select", 0, ""),
        (4, "confirm", 0, ""),
        (1, "installing", 58, "正在复制系统文件（约 9.4 GB，请稍候）…"),
        (2, "done", 100, ""),
    ];
    for (st, name, pct, msg) in cases {
        let v = View {
            disks: disks.clone(),
            sel: 0,
            state: st,
            prog: Prog { pct, msg: msg.to_string(), done: st == 2, ok: st == 2, detail: String::new() },
            hover: if st == 0 || st == 4 { 1 } else { 0 },
            result: "qianyu OS 1.0.0 已安装到 /dev/sda（40.0 GiB，BIOS + UEFI 双启动，根分区 /dev/sda3，UUID=2026-12-30）".to_string(),
        };
        unsafe {
            let surf = with_image(WIN_W, WIN_H, |cr, w, h| {
                let ts = TitleState {
                    title: "安装 qianyu OS 1.0.0".to_string(),
                    hover: None,
                    maximized: false,
                    focused: true,
                    icon: "files",
                };
                let _ = h;
                draw(cr, w, WIN_H, &v, &ts);
            });
            write_png(surf, &format!("{}/{}.png", dir, name));
        }
    }
    println!("安装器预览已生成到 {}", dir);
    0
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version" || a == "-v") {
        println!("qianyu-install 1.0.0");
        return;
    }
    if args.get(1).map(|s| s == "--list-disks").unwrap_or(false) {
        for d in list_disks() {
            println!("{}|{}|{}|{}", d.dev, human_size(d.size), d.model, if d.mounted { "mounted" } else { "free" });
        }
        return;
    }
    if args.get(1).map(|s| s == "--preview").unwrap_or(false) {
        let d = args.get(2).cloned().unwrap_or_else(|| "/tmp/qianyu-install-preview".to_string());
        std::process::exit(preview(&d));
    }
    if args.get(1).map(|s| s == "--cli").unwrap_or(false) {
        let mut disk_arg = String::new();
        let mut yes = false;
        let mut i = 2;
        while i < args.len() {
            match args[i].as_str() {
                "--disk" => {
                    i += 1;
                    if i < args.len() { disk_arg = args[i].clone(); }
                }
                "--yes" | "-y" => yes = true,
                _ => {}
            }
            i += 1;
        }
        if disk_arg.is_empty() || !yes {
            eprintln!("用法：qianyu-install --cli --disk /dev/sdX --yes");
            eprintln!("警告：安装会清空所选磁盘上的全部数据，请确认后再执行。");
            std::process::exit(2);
        }
        let disks = list_disks();
        let Some(disk) = disks.iter().find(|d| d.dev == disk_arg) else {
            eprintln!("QIANYU_INSTALL_FAIL|未找到磁盘 {}（可用：{}）", disk_arg, disks.iter().map(|d| d.dev.clone()).collect::<Vec<_>>().join(", "));
            std::process::exit(1);
        };
        match install_to_disk(disk, &|pct, msg| {
            println!("PROGRESS={}|{}", pct, msg);
            let _ = std::io::Write::flush(&mut std::io::stdout());
        }) {
            Ok(sum) => {
                println!("QIANYU_INSTALL_OK|{}", sum);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("QIANYU_INSTALL_FAIL|{}", e);
                std::process::exit(1);
            }
        }
    }

    let mut win = match Window::create_app("安装 qianyu OS 1.0.0", "qianyu-install", WIN_W, WIN_H, true, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-install] 启动界面失败: {}", e);
            std::process::exit(1);
        }
    };
    let mut view = View {
        disks: list_disks(),
        sel: 0,
        state: 0,
        prog: Prog::default(),
        hover: 0,
        result: String::new(),
    };
    let shared: Arc<Mutex<Prog>> = Arc::new(Mutex::new(Prog::default()));
    let mut dirty = true;
    loop {
        if win.closed {
            break;
        }
        if view.state == 1 {
            if let Ok(g) = shared.lock() {
                view.prog = g.clone();
            }
            if view.prog.done {
                if view.prog.ok {
                    view.state = 2;
                    view.result = view.prog.msg.clone();
                } else {
                    view.state = 3;
                }
                dirty = true;
            } else {
                dirty = true;
            }
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw(cr, w, h, &view, &ts) }) {
                dirty = false;
            }
        }
        let (cw, ch) = (win.width, win.height);
        for ev in win.pump(if view.state == 1 { 30 } else { 60 }) {
            match ev {
                Input::Close => {
                    if view.state != 1 {
                        win.close();
                    }
                }
                Input::Redraw | Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let (p, s) = buttons(cw, ch, view.state);
                    let mut nh = 0;
                    if inside(p, x, y) {
                        nh = 1;
                    } else if let Some(sr) = s {
                        if inside(sr, x, y) {
                            nh = 2;
                        }
                    } else if view.state == 0 {
                        for i in 0..view.disks.len().min(5) {
                            if inside(row_rect(i), x, y) {
                                nh = 10 + i as i32;
                            }
                        }
                    }
                    if nh != view.hover {
                        view.hover = nh;
                        dirty = true;
                    }
                }
                Input::PointerLeave => {
                    if view.hover != 0 {
                        view.hover = 0;
                        dirty = true;
                    }
                }
                Input::PointerButton { button, pressed, .. } => {
                    if pressed && button == 0x110 {
                        let (x, y) = (win.pointer_x, win.pointer_y);
                        let (p, s) = buttons(cw, ch, view.state);
                        match view.state {
                            0 => {
                                for i in 0..view.disks.len().min(5) {
                                    if inside(row_rect(i), x, y) {
                                        if !view.disks[i].mounted {
                                            view.sel = i;
                                            dirty = true;
                                        }
                                    }
                                }
                                if inside(p, x, y) && !view.disks.is_empty() {
                                    if view.sel >= view.disks.len() { view.sel = 0; }
                                    if !view.disks[view.sel].mounted {
                                        view.state = 4;
                                        dirty = true;
                                    }
                                } else if let Some(sr) = s {
                                    if inside(sr, x, y) {
                                        win.close();
                                    }
                                }
                            }
                            4 => {
                                if inside(p, x, y) {
                                    if let Some(disk) = view.disks.get(view.sel).cloned() {
                                        view.state = 1;
                                        view.prog = Prog { pct: 2, msg: "正在准备安装…".to_string(), done: false, ok: false, detail: String::new() };
                                        if let Ok(mut g) = shared.lock() { *g = view.prog.clone(); }
                                        let sh = shared.clone();
                                        std::thread::spawn(move || {
                                            let r = install_to_disk(&disk, &|pct, msg| {
                                                if let Ok(mut g) = sh.lock() {
                                                    g.pct = pct;
                                                    g.msg = msg.to_string();
                                                }
                                            });
                                            if let Ok(mut g) = sh.lock() {
                                                g.done = true;
                                                match r {
                                                    Ok(sum) => {
                                                        g.ok = true;
                                                        g.pct = 100;
                                                        g.msg = sum;
                                                    }
                                                    Err(e) => {
                                                        g.ok = false;
                                                        g.detail = e;
                                                        g.msg = "安装失败".to_string();
                                                    }
                                                }
                                            }
                                        });
                                        dirty = true;
                                    }
                                } else if let Some(sr) = s {
                                    if inside(sr, x, y) {
                                        view.state = 0;
                                        dirty = true;
                                    }
                                }
                            }
                            2 => {
                                if inside(p, x, y) {
                                    let _ = Command::new("/usr/bin/systemctl").arg("reboot").spawn();
                                    win.close();
                                }
                            }
                            3 => {
                                if inside(p, x, y) {
                                    win.close();
                                }
                            }
                            _ => {}
                        }
                    }
                }
                Input::Key(k) => {
                    if k.keysym == 0xff1b && view.state != 1 {
                        if view.state == 4 {
                            view.state = 0;
                            dirty = true;
                        } else {
                            win.close();
                        }
                    }
                }
                _ => {}
            }
        }
    }
}

extern "C" {
    fn cairo_new_path(cr: *mut c_void);
    fn cairo_move_to(cr: *mut c_void, x: f64, y: f64);
    fn cairo_line_to(cr: *mut c_void, x: f64, y: f64);
    fn cairo_close_path(cr: *mut c_void);
    fn cairo_fill(cr: *mut c_void);
    fn cairo_arc(cr: *mut c_void, xc: f64, yc: f64, r: f64, a1: f64, a2: f64);
    fn cairo_rectangle(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64);
    fn cairo_set_source_rgba(cr: *mut c_void, r: f64, g: f64, b: f64, a: f64);
    fn cairo_paint(cr: *mut c_void);
    fn cairo_set_line_width(cr: *mut c_void, w: f64);
    fn cairo_stroke(cr: *mut c_void);
    fn cairo_save(cr: *mut c_void);
    fn cairo_restore(cr: *mut c_void);
    fn cairo_fill_preserve(cr: *mut c_void);
    fn cairo_set_font_size(cr: *mut c_void, size: f64);
    fn cairo_show_text(cr: *mut c_void, text: *const i8);
    fn cairo_destroy(cr: *mut c_void);
    fn cairo_surface_destroy(surf: *mut c_void);
}