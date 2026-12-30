// qianyu-deb — qianyu OS 1.0.0 Debian 软件包安装器（纯 Rust，自研解析 .deb，不依赖 dpkg）
// 用法：
//   qianyu-deb <文件.deb>               图形界面：查看信息 → 点击「安装」→ 完成
//   qianyu-deb --cli <文件.deb>          命令行静默安装（返回码 0 成功）
//   qianyu-deb --uninstall <包名>        卸载已安装的软件包
//   qianyu-deb --info <文件.deb>         输出软件包信息（键=值）
//   qianyu-deb --preview <目录>          渲染界面预览 PNG（开发验证用）
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

const BG: u32 = PAPER;
const RECORD_DIR: &str = "/var/lib/qianyu-deb/installed";
const LOG_DIR: &str = "/var/lib/qianyu-deb/log";

fn safe_path() -> String {
    "/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin".to_string()
}

fn q(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

fn decomp(member: &str) -> Option<&'static str> {
    if member.ends_with(".xz") || member.ends_with(".lzma") {
        Some("xz -dc")
    } else if member.ends_with(".zst") {
        Some("zstd -dc")
    } else if member.ends_with(".gz") {
        Some("gzip -dc")
    } else if member.ends_with(".bz2") {
        Some("bzip2 -dc")
    } else {
        None
    }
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
    Ok(String::from_utf8_lossy(&out.stdout).to_string())
}

/// 解压 ar 包成员到目录（tar 通过标准输入读，自动兼容 xz/zst/gz）
fn extract_member(work: &Path, member: &str, dest: &Path) -> Result<(), String> {
    let src = q(&work.join(member).to_string_lossy());
    let d = q(&dest.to_string_lossy());
    let cmd = match decomp(member) {
        Some(dc) => format!("{} {} | tar -xf - -C {}", dc, src, d),
        None => format!("tar -xf {} -C {}", src, d),
    };
    sh_out(&cmd).map(|_| ())
}

fn list_member(work: &Path, member: &str) -> Result<Vec<String>, String> {
    let src = q(&work.join(member).to_string_lossy());
    let cmd = match decomp(member) {
        Some(dc) => format!("{} {} | tar -tf -", dc, src),
        None => format!("tar -tf {}", src),
    };
    let out = sh_out(&cmd)?;
    Ok(out.lines().filter(|l| !l.trim().is_empty()).map(|l| l.to_string()).collect())
}

fn make_work() -> PathBuf {
    let t = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_nanos()).unwrap_or(0);
    let p = PathBuf::from(format!("/tmp/qianyu-deb-{}-{}", std::process::id(), t));
    let _ = fs::create_dir_all(&p);
    p
}

fn unpack_ar(deb: &Path, work: &Path) -> Result<Vec<String>, String> {
    let out = Command::new("/usr/bin/ar")
        .arg("x")
        .arg(deb)
        .current_dir(work)
        .env("PATH", safe_path())
        .output()
        .map_err(|e| format!("无法解包 .deb（ar 启动失败：{}）", e))?;
    if !out.status.success() {
        let err = String::from_utf8_lossy(&out.stderr).trim().to_string();
        return Err(format!("不是有效的 .deb 软件包：{}", err));
    }
    let mut names = Vec::new();
    if let Ok(rd) = fs::read_dir(work) {
        for e in rd.flatten() {
            if let Some(n) = e.file_name().to_str() {
                names.push(n.to_string());
            }
        }
    }
    Ok(names)
}

fn find_member(names: &[String], prefix: &str) -> Option<String> {
    names.iter().find(|n| n.starts_with(prefix)).cloned()
}

fn parse_control(txt: &str) -> Vec<(String, String)> {
    let mut out: Vec<(String, String)> = Vec::new();
    for line in txt.lines() {
        if line.starts_with(' ') || line.starts_with('\t') {
            if let Some(last) = out.last_mut() {
                last.1.push('\n');
                last.1.push_str(line.trim());
            }
        } else if let Some(pos) = line.find(':') {
            let k = line[..pos].trim().to_string();
            let v = line[pos + 1..].trim().to_string();
            out.push((k, v));
        }
    }
    out
}

fn field(v: &[(String, String)], name: &str) -> String {
    v.iter().find(|(k, _)| k.eq_ignore_ascii_case(name)).map(|(_, v)| v.clone()).unwrap_or_default()
}

fn size_text(n: u64) -> String {
    if n < 1024 {
        format!("{} 字节", n)
    } else if n < 1024 * 1024 {
        format!("{:.1} KB", n as f64 / 1024.0)
    } else if n < 1024 * 1024 * 1024 {
        format!("{:.1} MB", n as f64 / (1024.0 * 1024.0))
    } else {
        format!("{:.2} GB", n as f64 / (1024.0 * 1024.0 * 1024.0))
    }
}

#[derive(Clone, Default)]
struct DebInfo {
    path: String,
    package: String,
    version: String,
    arch: String,
    desc: String,
    depends: String,
    maintainer: String,
    installed_size: u64,
    file_size: u64,
}

fn read_info(deb: &Path) -> Result<DebInfo, String> {
    if !deb.is_file() {
        return Err(format!("找不到文件：{}", deb.display()));
    }
    let work = make_work();
    let r = (|| -> Result<DebInfo, String> {
        let names = unpack_ar(deb, &work)?;
        let ctl = find_member(&names, "control.tar").ok_or_else(|| "软件包缺少 control.tar（不是有效的 .deb）".to_string())?;
        let ctrl_dir = work.join("ctrl");
        fs::create_dir_all(&ctrl_dir).map_err(|e| format!("创建临时目录失败：{}", e))?;
        extract_member(&work, &ctl, &ctrl_dir)?;
        let text = fs::read_to_string(ctrl_dir.join("control")).map_err(|_| "软件包缺少 control 信息文件".to_string())?;
        let kv = parse_control(&text);
        let mut desc = field(&kv, "Description");
        // 首行作为简介，后续行直接保留
        if desc.is_empty() {
            desc = "（该软件包未提供说明）".to_string();
        }
        let ins = field(&kv, "Installed-Size").trim().parse::<u64>().unwrap_or(0) * 1024;
        Ok(DebInfo {
            path: deb.to_string_lossy().to_string(),
            package: field(&kv, "Package"),
            version: field(&kv, "Version"),
            arch: field(&kv, "Architecture"),
            desc,
            depends: field(&kv, "Depends"),
            maintainer: field(&kv, "Maintainer"),
            installed_size: ins,
            file_size: fs::metadata(deb).map(|m| m.len()).unwrap_or(0),
        })
    })();
    let _ = fs::remove_dir_all(&work);
    r
}

/// 图形界面阶段一：解包控制信息并解析（安装时复用同一逻辑）
fn extract_control(deb: &Path, work: &Path) -> Result<(DebInfo, String, String, PathBuf), String> {
    let names = unpack_ar(deb, work)?;
    let ctl = find_member(&names, "control.tar").ok_or_else(|| "软件包缺少 control.tar（不是有效的 .deb）".to_string())?;
    let data = find_member(&names, "data.tar").ok_or_else(|| "软件包缺少 data.tar（不是有效的 .deb）".to_string())?;
    let ctrl_dir = work.join("ctrl");
    fs::create_dir_all(&ctrl_dir).map_err(|e| format!("创建临时目录失败：{}", e))?;
    extract_member(work, &ctl, &ctrl_dir)?;
    let text = fs::read_to_string(ctrl_dir.join("control")).map_err(|_| "软件包缺少 control 信息文件".to_string())?;
    let kv = parse_control(&text);
    let mut desc = field(&kv, "Description");
    if desc.is_empty() {
        desc = "（该软件包未提供说明）".to_string();
    }
    let ins = field(&kv, "Installed-Size").trim().parse::<u64>().unwrap_or(0) * 1024;
    let info = DebInfo {
        path: deb.to_string_lossy().to_string(),
        package: field(&kv, "Package"),
        version: field(&kv, "Version"),
        arch: field(&kv, "Architecture"),
        desc,
        depends: field(&kv, "Depends"),
        maintainer: field(&kv, "Maintainer"),
        installed_size: ins,
        file_size: fs::metadata(deb).map(|m| m.len()).unwrap_or(0),
    };
    if info.package.is_empty() {
        return Err("软件包缺少包名（Package 字段）".to_string());
    }
    Ok((info, ctl, data, ctrl_dir))
}

fn arch_ok(arch: &str) -> bool {
    let a = arch.trim();
    a.is_empty() || a == "all" || a == "amd64" || a == "x86_64"
}

fn append_log(pkg: &str, text: &str) {
    let _ = fs::create_dir_all(LOG_DIR);
    let p = Path::new(LOG_DIR).join(format!("{}.log", pkg));
    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(p) {
        use std::io::Write as _;
        let _ = writeln!(f, "{}", text);
    }
}

fn run_ldconfig() {
    for c in ["/sbin/ldconfig", "/usr/sbin/ldconfig"] {
        if Path::new(c).exists() {
            let _ = Command::new(c).env("PATH", safe_path()).stdout(Stdio::null()).stderr(Stdio::null()).status();
            break;
        }
    }
}

fn install_deb<F: Fn(i32, &str)>(deb: &Path, cb: F) -> Result<String, String> {
    cb(4, "正在读取软件包信息…");
    let work = make_work();
    let res = (|| -> Result<String, String> {
        let (info, _ctl, data, ctrl_dir) = extract_control(deb, &work)?;
        if !arch_ok(&info.arch) {
            return Err(format!("不支持的架构：{}（本系统为 amd64，请使用 amd64 或 all 架构的软件包）", info.arch));
        }
        cb(18, &format!("准备安装 {} {}…", info.package, info.version));

        // 1) 统计要安装的文件清单
        let files = list_member(&work, &data).unwrap_or_default();
        cb(33, &format!("正在解压软件包（共 {} 个文件）…", files.len()));

        // 2) 解压数据到系统根目录
        let root = Path::new("/");
        extract_member(&work, &data, root).map_err(|e| format!("解压软件包文件失败：{}", e))?;
        cb(74, "正在登记安装信息…");

        // 3) 记录安装清单（供卸载使用）
        let rec = Path::new(RECORD_DIR);
        fs::create_dir_all(rec).map_err(|e| format!("创建安装记录目录失败：{}", e))?;
        let list_path = rec.join(format!("{}.list", info.package));
        let mut content = format!(
            "# qianyu-deb 安装记录\n# 软件包：{} {}\n# 架构：{}\n# 来源：{}\n",
            info.package, info.version, info.arch, info.path
        );
        for f in &files {
            content.push_str(f);
            content.push('\n');
        }
        fs::write(&list_path, content).map_err(|e| format!("写入安装记录失败：{}", e))?;

        // 4) 尽力运行维护脚本（postinst），失败不影响安装结果但写入日志
        cb(84, "正在执行安装脚本…");
        let postinst = ctrl_dir.join("postinst");
        if postinst.is_file() {
            let out = Command::new("/bin/sh")
                .arg(&postinst)
                .arg("configure")
                .current_dir("/")
                .env("PATH", safe_path())
                .env("DEBIAN_FRONTEND", "noninteractive")
                .env("LC_ALL", "C.UTF-8")
                .output();
            match out {
                Ok(o) => {
                    let log = format!(
                        "[postinst] 返回码={}\n--- 输出 ---\n{}\n--- 错误 ---\n{}\n",
                        o.status.code().unwrap_or(-1),
                        String::from_utf8_lossy(&o.stdout),
                        String::from_utf8_lossy(&o.stderr)
                    );
                    append_log(&info.package, &log);
                }
                Err(e) => append_log(&info.package, &format!("[postinst] 无法运行：{}\n", e)),
            }
        }
        cb(94, "正在刷新系统链接库…");
        run_ldconfig();
        append_log(
            &info.package,
            &format!(
                "安装 {} {}（{} 个文件）时间戳={}",
                info.package,
                info.version,
                files.len(),
                SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
            ),
        );
        cb(100, "安装完成");
        let mut sum = format!("{} {} 安装成功（{} 个文件）", info.package, info.version, files.len());
        if !info.depends.trim().is_empty() {
            sum.push_str(&format!("。该软件包声明依赖：{}", info.depends.replace('\n', " ")));
        }
        Ok(sum)
    })();
    let _ = fs::remove_dir_all(&work);
    res
}

fn uninstall_pkg(name: &str) -> Result<String, String> {
    let n = name.trim();
    if n.is_empty() || n.contains('/') || n.contains("..") {
        return Err("包名无效".to_string());
    }
    let list_path = Path::new(RECORD_DIR).join(format!("{}.list", n));
    if !list_path.is_file() {
        return Err(format!("未找到已安装的软件包：{}", n));
    }
    let txt = fs::read_to_string(&list_path).map_err(|e| format!("读取安装记录失败：{}", e))?;
    let mut files: Vec<String> = Vec::new();
    let mut dirs: Vec<String> = Vec::new();
    for line in txt.lines() {
        let l = line.trim_end();
        if l.is_empty() || l.starts_with('#') {
            continue;
        }
        let rel = l.trim_start_matches("./").trim_start_matches('/');
        if rel.is_empty() || rel.split('/').any(|c| c == "..") {
            continue;
        }
        let p = PathBuf::from("/").join(rel);
        if l.ends_with('/') {
            dirs.push(p.to_string_lossy().to_string());
        } else {
            files.push(p.to_string_lossy().to_string());
        }
    }
    let mut removed = 0usize;
    for f in &files {
        if fs::remove_file(f).is_ok() {
            removed += 1;
        }
    }
    // 目录按深度倒序删除（仅空目录会被删掉）
    dirs.sort_by(|a, b| b.matches('/').count().cmp(&a.matches('/').count()).then(b.len().cmp(&a.len())));
    for d in &dirs {
        let p = Path::new(d);
        if p != Path::new("/") && p != Path::new("/usr") && p != Path::new("/etc") && p != Path::new("/var") && p != Path::new("/opt") {
            let _ = fs::remove_dir(p);
        }
    }
    let _ = fs::remove_file(&list_path);
    run_ldconfig();
    append_log(
        n,
        &format!("卸载完成，删除 {} 个文件（{}）", removed, SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)),
    );
    Ok(format!("已卸载：{}（删除 {} 个文件）", n, removed))
}

// ───────────────────────────── 图形界面 ─────────────────────────────

#[derive(Clone)]
struct Prog {
    pct: i32,
    msg: String,
    done: bool,
    ok: bool,
    detail: String,
}

const WIN_W: i32 = 640;
const WIN_H: i32 = 520;

unsafe fn draw_deb_icon(cr: *mut c_void, x: f64, y: f64, s: f64) {
    let r = s * 0.30;
    grad_rrect(cr, x, y, s, s, r, 0xFFB3CF, 0xFF7FAE);
    // 白色文件折角 + 中文「包」标识
    let p = s / 64.0;
    text_c(cr, "DEB", x + s / 2.0, y + s / 2.0 - 1.0 * p, &format!("Noto Sans CJK SC Bold {}px", (13.0 * p).max(9.0).round()), hx(0xFFFFFF, 0.98));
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

struct View {
    info: DebInfo,
    desc_lines: Vec<String>,
    state: u8, // 0 确认安装 1 正在安装 2 安装成功 3 安装失败
    prog: Prog,
    hover: u8, // 0 无 1 主按钮 2 次按钮
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, v: &View, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 顶部信息卡
    fill_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(0xFFF3F8, 1.0));
    stroke_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(PINK_LINE, 0.9), 1.0);
    let ic_x = 44.0;
    let ic_y = 76.0;
    fill_circle(cr, ic_x + 38.0, ic_y + 40.0, 42.0, hx(0xFFE3EE, 0.9));
    draw_deb_icon(cr, ic_x + 12.0, ic_y + 14.0, 52.0);

    let name = if v.info.package.is_empty() { "未知软件包".to_string() } else { v.info.package.clone() };
    text_l(cr, &name, 148.0, 92.0, "Noto Sans CJK SC Bold 18px", hx(INK, 1.0));
    let meta = format!(
        "版本 {} · 架构 {} · 安装大小 {}",
        if v.info.version.is_empty() { "未知" } else { &v.info.version },
        if v.info.arch.is_empty() { "未知" } else { &v.info.arch },
        size_text(v.info.installed_size.max(v.info.file_size))
    );
    text_l(cr, &meta, 148.0, 120.0, "Noto Sans CJK SC 12px", hx(INK2, 0.95));
    let mt = if v.info.maintainer.is_empty() { "维护者：未提供".to_string() } else { format!("维护者：{}", v.info.maintainer) };
    save(cr);
    clip_rect(cr, 148.0, 128.0, wf - 190.0, 24.0);
    text_l(cr, &mt, 148.0, 140.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
    restore(cr);

    // 说明区
    text_l(cr, "软件包说明", 34.0, 198.0, "Noto Sans CJK SC Bold 13px", hx(INK, 0.95));
    let mut y = 224.0;
    if v.desc_lines.is_empty() {
        text_l(cr, "（该软件包未提供说明）", 34.0, y, "Noto Sans CJK SC 12.5px", hx(INK2, 0.85));
    }
    for l in &v.desc_lines {
        text_l(cr, l, 34.0, y, "Noto Sans CJK SC 12.5px", hx(INK, 0.86));
        y += 23.0;
    }

    // 进度条（安装开始后显示）
    let bar_x = 34.0;
    let bar_w = wf - 68.0;
    let bar_y = hf - 142.0;
    if v.state != 0 {
        fill_rrect(cr, bar_x, bar_y, bar_w, 14.0, 7.0, hx(0xF3E4EC, 1.0));
        let frac = (v.prog.pct.clamp(0, 100) as f64) / 100.0;
        if frac > 0.0 {
            let fw = (bar_w * frac).max(14.0);
            grad_rrect(cr, bar_x, bar_y, fw, 14.0, 7.0, 0xFFB3CF, 0xFF7FAE);
        }
        let pct_txt = format!("{}%", v.prog.pct.clamp(0, 100));
        text_r(cr, &pct_txt, wf - 34.0, bar_y - 16.0, "Noto Sans CJK SC Bold 12px", hx(INK2, 0.95));
        text_l(cr, &v.prog.msg, bar_x, bar_y - 16.0, "Noto Sans CJK SC 12px", hx(INK, 0.9));
    }

    // 结果/错误提示
    let tip_y = hf - 112.0;
    match v.state {
        2 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xDDF6EC, 1.0));
            text_l(cr, "安装完成，可以开始使用该软件了～", bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC Medium 12px", hx(0x2E8B74, 0.98));
        }
        3 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xFFE1E8, 1.0));
            save(cr);
            clip_rect(cr, bar_x + 12.0, tip_y - 12.0, bar_w - 24.0, 30.0);
            text_l(cr, &format!("安装失败：{}", v.prog.detail.replace('\n', " ")), bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC Medium 12px", hx(0xC2456E, 0.98));
            restore(cr);
        }
        0 => {
            text_l(cr, "点击「安装」将把文件释放到系统目录，并自动登记卸载信息。", bar_x, tip_y + 3.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
        }
        _ => {}
    }

    // 底部按钮
    let bh = 40.0;
    let by = hf - 58.0;
    match v.state {
        0 => {
            let pw = 118.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            draw_button(cr, sx, by, sw, bh, "取消", v.hover == 2, false, false);
            draw_button(cr, px, by, pw, bh, "安装", v.hover == 1, true, false);
        }
        1 => {
            let pw = 138.0;
            draw_button(cr, wf - 34.0 - pw, by, pw, bh, "正在安装…", false, true, true);
        }
        2 | 3 => {
            let pw = 118.0;
            let label = if v.state == 2 { "完成" } else { "关闭" };
            draw_button(cr, wf - 34.0 - pw, by, pw, bh, label, v.hover == 1, v.state == 2, false);
        }
        _ => {}
    }
}

fn btn_rects(w: i32, h: i32, state: u8) -> (Option<(f64, f64, f64, f64)>, Option<(f64, f64, f64, f64)>) {
    let wf = w as f64;
    let hf = h as f64;
    let bh = 40.0;
    let by = hf - 58.0;
    match state {
        0 => {
            let pw = 118.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            (Some((px, by, pw, bh)), Some((sx, by, sw, bh)))
        }
        1 => (None, None),
        2 | 3 => {
            let pw = 118.0;
            (Some((wf - 34.0 - pw, by, pw, bh)), None)
        }
        _ => (None, None),
    }
}

fn preview(dir: &str) -> i32 {
    let _ = fs::create_dir_all(dir);
    let info = DebInfo {
        path: "/home/用户/下载/示例软件_1.2.0_amd64.deb".to_string(),
        package: "示例软件".to_string(),
        version: "1.2.0".to_string(),
        arch: "amd64".to_string(),
        desc: "乾羽示例软件是一款演示用工具软件。\n本软件包用于展示 qianyu 软件包安装器的界面与流程。\n安装后会出现在应用菜单中。".to_string(),
        depends: "libc6".to_string(),
        maintainer: "蒙阴乾羽网络科技有限公司 <qy@qycn.cc>".to_string(),
        installed_size: 18 * 1024 * 1024,
        file_size: 5 * 1024 * 1024,
    };
    let states: [(u8, &str, i32, &str); 3] = [
        (0, "confirm", 0, ""),
        (1, "installing", 62, "正在解压软件包（共 128 个文件）…"),
        (2, "done", 100, "安装完成"),
    ];
    for (st, name, pct, msg) in states {
        let mut v = View {
            info: info.clone(),
            desc_lines: Vec::new(),
            state: st,
            prog: Prog { pct, msg: msg.to_string(), done: st == 2, ok: st == 2, detail: String::new() },
            hover: if st == 0 { 1 } else { 0 },
        };
        unsafe {
            let surf = with_image(WIN_W, WIN_H, |cr, w, h| {
                let mut d = Vec::new();
                for para in v.info.desc.split('\n') {
                    for l in wrap_lines(cr, para, "Noto Sans CJK SC 12.5px", (w - 68) as f64) {
                        if d.len() < 5 {
                            d.push(l);
                        }
                    }
                }
                v.desc_lines = d;
                let ts = TitleState {
                    title: "软件包安装器 — qianyu OS".to_string(),
                    hover: None,
                    maximized: false,
                    focused: true,
                    icon: "files",
                };
                let _ = h;
                draw(cr, w, WIN_H, &v, &ts);
            });
            let p = format!("{}/{}.png", dir, name);
            write_png(surf, &p);
        }
    }
    println!("安装器预览已生成到 {}", dir);
    0
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version" || a == "-v") {
        println!("qianyu-deb 1.0.0");
        return;
    }

    // ── 命令行模式 ──
    if args.get(1).map(|s| s == "--cli").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            eprintln!("用法：qianyu-deb --cli <文件.deb>");
            std::process::exit(2);
        };
        let r = install_deb(Path::new(p), |pct, msg| {
            println!("PROGRESS={}|{}", pct, msg);
            let _ = std::io::Write::flush(&mut std::io::stdout());
        });
        match r {
            Ok(sum) => {
                println!("QIANYU_DEB_OK|{}", sum);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("QIANYU_DEB_FAIL|{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--uninstall" || s == "-r").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            eprintln!("用法：qianyu-deb --uninstall <包名>");
            std::process::exit(2);
        };
        match uninstall_pkg(p) {
            Ok(m) => {
                println!("{}", m);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("卸载失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--info").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            eprintln!("用法：qianyu-deb --info <文件.deb>");
            std::process::exit(2);
        };
        match read_info(Path::new(p)) {
            Ok(i) => {
                println!("package={}", i.package);
                println!("version={}", i.version);
                println!("arch={}", i.arch);
                println!("file_size={}", i.file_size);
                println!("installed_size={}", i.installed_size);
                println!("maintainer={}", i.maintainer);
                println!("depends={}", i.depends);
                println!("description={}", i.desc.replace('\n', "\\n"));
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("读取失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--preview").unwrap_or(false) {
        let d = args.get(2).cloned().unwrap_or_else(|| "/tmp/qianyu-deb-preview".to_string());
        std::process::exit(preview(&d));
    }

    // ── 图形界面模式 ──
    let deb_path = args.get(1).cloned().unwrap_or_default();
    let info = match read_info(Path::new(&deb_path)) {
        Ok(i) => i,
        Err(e) => {
            let _ = Command::new("/usr/bin/qianyu-notice")
                .arg("无法打开软件包")
                .arg(e.clone())
                .arg("files")
                .stdin(Stdio::null())
                .spawn();
            eprintln!("[qianyu-deb] {}", e);
            std::process::exit(1);
        }
    };

    let mut win = match Window::create_app("软件包安装器 — qianyu OS", "qianyu-deb", WIN_W, WIN_H, true, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-deb] 启动界面失败: {}", e);
            std::process::exit(1);
        }
    };

    // 预先折行说明文字
    let desc_lines: Vec<String> = unsafe {
        let surf = cairo_image_surface_create(0, 8, 8);
        let cr = cairo_create(surf);
        let mut v: Vec<String> = Vec::new();
        for para in info.desc.split('\n') {
            if para.trim().is_empty() {
                continue;
            }
            for l in wrap_lines(cr, para, "Noto Sans CJK SC 12.5px", (WIN_W - 68) as f64) {
                if v.len() < 5 {
                    v.push(l);
                }
            }
        }
        cairo_destroy(cr);
        cairo_surface_destroy(surf);
        v
    };

    let mut view = View {
        info: info.clone(),
        desc_lines,
        state: 0,
        prog: Prog { pct: 0, msg: String::new(), done: false, ok: false, detail: String::new() },
        hover: 0,
    };
    let shared: Arc<Mutex<Prog>> = Arc::new(Mutex::new(Prog { pct: 0, msg: "准备安装…".to_string(), done: false, ok: false, detail: String::new() }));
    let mut dirty = true;
    loop {
        if win.closed {
            break;
        }
        // 安装进行中：同步后台线程进度
        if view.state == 1 {
            if let Ok(g) = shared.lock() {
                view.prog = g.clone();
            }
            if view.prog.done {
                if view.prog.ok {
                    view.state = 2;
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
        let (cur_w, cur_h) = (win.width, win.height);
        for ev in win.pump(if view.state == 1 { 30 } else { 60 }) {
            match ev {
                Input::Close => {
                    if view.state != 1 {
                        win.close();
                    }
                }
                Input::Redraw | Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let (p, s) = btn_rects(cur_w, cur_h, view.state);
                    let inside = |r: Option<(f64, f64, f64, f64)>| -> bool {
                        match r {
                            Some((rx, ry, rw, rh)) => x >= rx && x <= rx + rw && y >= ry && y <= ry + rh,
                            None => false,
                        }
                    };
                    let nh = if inside(p) {
                        1
                    } else if inside(s) {
                        2
                    } else {
                        0
                    };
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
                        let (p, s) = btn_rects(cur_w, cur_h, view.state);
                        let inside = |r: Option<(f64, f64, f64, f64)>| -> bool {
                            match r {
                                Some((rx, ry, rw, rh)) => x >= rx && x <= rx + rw && y >= ry && y <= ry + rh,
                                None => false,
                            }
                        };
                        match view.state {
                            0 => {
                                if inside(p) {
                                    // 开始安装
                                    view.state = 1;
                                    view.prog = Prog { pct: 2, msg: "正在准备…".to_string(), done: false, ok: false, detail: String::new() };
                                    if let Ok(mut g) = shared.lock() {
                                        *g = view.prog.clone();
                                    }
                                    let sh = shared.clone();
                                    let path = PathBuf::from(&view.info.path);
                                    std::thread::spawn(move || {
                                        let r = install_deb(&path, |pct, msg| {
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
                                } else if inside(s) {
                                    win.close();
                                }
                            }
                            2 | 3 => {
                                if inside(p) {
                                    win.close();
                                }
                            }
                            _ => {}
                        }
                    }
                }
                Input::Key(k) => {
                    if k.keysym == 0xff1b && view.state != 1 {
                        win.close();
                    }
                }
                _ => {}
            }
        }
    }
}

extern "C" {
    fn cairo_image_surface_create(format: i32, w: i32, h: i32) -> *mut c_void;
    fn cairo_create(surf: *mut c_void) -> *mut c_void;
    fn cairo_destroy(cr: *mut c_void);
    fn cairo_surface_destroy(surf: *mut c_void);
}
