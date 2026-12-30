// qianyu-exe — qianyu OS 1.0.0 Windows 应用安装器（纯 Rust + qianyu-ui，内置 Wine 兼容层）
// 用法：
//   qianyu-exe <文件.exe>                图形界面：查看信息 → 「安装并运行」→ 桌面快捷方式 + 启动
//   qianyu-exe --cli <文件.exe>          命令行静默安装并启动
//   qianyu-exe --launch <标识>           通过 Wine 启动已安装的程序
//   qianyu-exe --uninstall <标识>        卸载应用（删除程序文件、兼容层数据与桌面快捷方式）
//   qianyu-exe --info <文件.exe>         输出程序信息（键=值）
//   qianyu-exe --preview <目录>          渲染界面预览 PNG（开发验证用）
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

const BG: u32 = PAPER;

fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/root".to_string()))
}
fn apps_dir() -> PathBuf {
    home().join(".local/share/qianyu/apps")
}
fn desk_dir() -> PathBuf {
    home().join(".local/share/qianyu/desktop")
}
fn wineprefix() -> PathBuf {
    home().join(".local/share/qianyu/wineprefix")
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
struct ExeInfo {
    path: String,
    base: String, // 不带扩展名的文件名
    bits: String, // "32 位" / "64 位"
    arch: String, // "x86" / "x64" / "ARM" / "未知"
    size: u64,
}

fn read_exe_info(p: &Path) -> Result<ExeInfo, String> {
    if !p.is_file() {
        return Err(format!("找不到文件：{}", p.display()));
    }
    let mut f = fs::File::open(p).map_err(|e| format!("无法读取文件：{}", e))?;
    let mut dos = [0u8; 64];
    f.read_exact(&mut dos).map_err(|_| "文件太小，不是有效的 Windows 程序（.exe）".to_string())?;
    if &dos[0..2] != b"MZ" {
        return Err("不是有效的 Windows 程序（缺少 MZ 文件头）".to_string());
    }
    let pe_off = u32::from_le_bytes([dos[0x3c], dos[0x3d], dos[0x3e], dos[0x3f]]) as u64;
    f.seek(SeekFrom::Start(pe_off)).map_err(|_| "读取程序头失败".to_string())?;
    let mut hdr = [0u8; 6];
    f.read_exact(&mut hdr).map_err(|_| "不是有效的 Windows 可执行程序（PE 头缺失）".to_string())?;
    if &hdr[0..4] != b"PE\0\0" {
        return Err("不是有效的 Windows 可执行程序（缺少 PE 标识）".to_string());
    }
    let machine = u16::from_le_bytes([hdr[4], hdr[5]]);
    let (bits, arch) = match machine {
        0x014c => ("32 位", "x86"),
        0x8664 => ("64 位", "x64"),
        0x01c0 | 0x01c4 => ("32 位", "ARM"),
        0xaa64 => ("64 位", "ARM64"),
        _ => ("未知位数", "未知"),
    };
    let base = p.file_stem().and_then(|s| s.to_str()).unwrap_or("程序").to_string();
    Ok(ExeInfo {
        path: p.to_string_lossy().to_string(),
        base,
        bits: bits.to_string(),
        arch: arch.to_string(),
        size: fs::metadata(p).map(|m| m.len()).unwrap_or(0),
    })
}

fn slugify(base: &str) -> String {
    let mut s = String::new();
    for ch in base.chars() {
        if ch.is_ascii_alphanumeric() {
            s.push(ch.to_ascii_lowercase());
        } else if !s.ends_with('_') && !s.is_empty() {
            s.push('_');
        }
        if s.len() >= 24 {
            break;
        }
    }
    let s = s.trim_matches('_').to_string();
    if s.is_empty() { "app".to_string() } else { s }
}

fn unique_slug(base: &str) -> String {
    let root = slugify(base);
    let mut slug = root.clone();
    let mut n = 2;
    while apps_dir().join(&slug).exists() || desk_dir().join(format!("{}.conf", slug)).exists() {
        slug = format!("{}{}", root, n);
        n += 1;
    }
    slug
}

fn launch(cmd: &str) {
    let full = format!("{} >> /var/log/qianyu/wine.log 2>&1 &", cmd);
    let _ = Command::new("/bin/sh").arg("-c").arg(full).stdin(Stdio::null()).spawn();
}

fn wine_bin() -> Option<&'static str> {
    for p in ["/usr/bin/wine", "/usr/bin/wine64", "/usr/lib/wine/wine64"] {
        if Path::new(p).exists() {
            return Some(p);
        }
    }
    None
}

fn append_wine_log(txt: &str) {
    let _ = fs::OpenOptions::new().create(true).append(true).open("/var/log/qianyu/wine.log").map(|mut f| {
        use std::io::Write as _;
        let _ = writeln!(f, "[{}] {}", unix_now(), txt);
    });
}

fn unix_now() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
}

/// 初始化 Wine 前缀（仅首次），并启用 Wine 9 的 Wayland 图形驱动（适配 qianyu 的 Wayland 桌面）
fn init_prefix() -> Result<(), String> {
    let Some(wine) = wine_bin() else {
        return Err("系统未找到 Wine 兼容层（/usr/bin/wine）".to_string());
    };
    let prefix = wineprefix();
    fs::create_dir_all(&prefix).map_err(|e| format!("无法创建兼容层目录：{}", e))?;
    let ready = prefix.join(".qianyu-ready");
    if ready.exists() {
        return Ok(());
    }
    let _ = fs::create_dir_all("/var/log/qianyu");
    // 优先使用系统预装的兼容层模板：硬链接复制（不占额外磁盘、秒级完成），注册表做真实拷贝以便每个用户独立
    const TPL: &str = "/usr/share/qianyu/wineprefix-template";
    if Path::new(TPL).join(".qianyu-ready").exists() {
        let script = format!(
            "cp -al {t}/. {p}/ 2>/dev/null || cp -a {t}/. {p}/; cp -f {t}/*.reg {p}/ 2>/dev/null; touch {r}",
            t = q(TPL),
            p = q(&prefix.to_string_lossy()),
            r = q(&ready.to_string_lossy())
        );
        append_wine_log(&format!("从预装模板初始化 Wine 兼容层：{}", script));
        let st = Command::new("/bin/sh").arg("-c").arg(&script).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).status();
        if st.map(|s| s.success()).unwrap_or(false) && ready.exists() {
            return Ok(());
        }
    }
    let script = format!(
        "export WINEPREFIX={p} WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml='; export PATH=/usr/bin:/bin:/usr/sbin:/sbin; \
         '{w}' wineboot --init >> /var/log/qianyu/wine.log 2>&1; \
         '{w}' reg add 'HKCU\\Software\\Wine\\Drivers' /v Graphics /d wayland /f >> /var/log/qianyu/wine.log 2>&1; \
         touch '{r}'",
        p = q(&prefix.to_string_lossy()),
        w = wine,
        r = q(&ready.to_string_lossy())
    );
    append_wine_log(&format!("初始化 Wine 兼容层：{}", script));
    // 注意：不能用 output() 捕获管道 —— wineboot/wineserver 会继承管道导致永久等待；脚本已自行写入日志文件
    let st = Command::new("/bin/sh")
        .arg("-c")
        .arg(&script)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map_err(|e| format!("无法启动兼容层初始化：{}", e))?;
    if !ready.exists() {
        return Err(format!("兼容层初始化失败（返回码 {:?}）", st.code()));
    }
    Ok(())
}

fn q(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

fn launch_app(slug: &str) -> Result<(), String> {
    if slug.is_empty() || slug.contains('/') || slug.contains("..") {
        return Err("应用标识无效".to_string());
    }
    let Some(wine) = wine_bin() else {
        return Err("系统未找到 Wine 兼容层（/usr/bin/wine）".to_string());
    };
    let dir = apps_dir().join(slug);
    let exe = dir.join("app.exe");
    if !exe.is_file() {
        return Err(format!("未找到已安装的程序：{}", slug));
    }
    let _ = fs::create_dir_all("/var/log/qianyu");
    let script = format!(
        "export WINEPREFIX={p} WINEDEBUG=\"${{QIANYU_WINEDEBUG:-fixme-all,err+all}}\" WINEDLLOVERRIDES='mscoree,mshtml=' GTK_IM_MODULE= XMODIFIERS=; \
         export PATH=/usr/bin:/bin:/usr/sbin:/sbin; cd {d}; '{w}' './app.exe' >> /var/log/qianyu/wine.log 2>&1",
        p = q(&wineprefix().to_string_lossy()),
        d = q(&dir.to_string_lossy()),
        w = wine
    );
    append_wine_log(&format!("启动应用 {}: {}", slug, script));
    let full = format!("{} &", script);
    Command::new("/bin/sh").arg("-c").arg(full).stdin(Stdio::null()).spawn().map_err(|e| format!("启动失败：{}", e))?;
    Ok(())
}

fn write_shortcut(slug: &str, name: &str) {
    let d = desk_dir();
    let _ = fs::create_dir_all(&d);
    let txt = format!(
        "# qianyu 桌面快捷方式（由 qianyu-exe 安装器创建）\nslug={}\nname={}\ncmd=/usr/bin/qianyu-exe --launch {}\nuninstall=/usr/bin/qianyu-exe --uninstall {}\nicon=exe\n",
        slug, name, slug, slug
    );
    let _ = fs::write(d.join(format!("{}.conf", slug)), txt);
}

fn install_exe<F: Fn(i32, &str)>(exe: &Path, cb: F) -> Result<String, String> {
    cb(5, "正在读取程序信息…");
    let info = read_exe_info(exe)?;
    if info.bits == "未知位数" {
        return Err(format!("不支持的程序类型（机器码 {}）", info.arch));
    }
    let slug = unique_slug(&info.base);
    let dir = apps_dir().join(&slug);
    cb(16, "正在创建应用目录…");
    fs::create_dir_all(&dir).map_err(|e| format!("创建应用目录失败：{}", e))?;
    cb(30, "正在复制程序文件…");
    fs::copy(exe, dir.join("app.exe")).map_err(|e| format!("复制程序文件失败：{}", e))?;
    let meta = format!(
        "# qianyu-exe 应用信息\nslug={}\nname={}\narch={}\nsource={}\ninstalled_at={}\n",
        slug, info.base, info.arch, info.path, unix_now()
    );
    let _ = fs::write(dir.join("meta.conf"), meta);
    cb(52, "正在配置兼容环境（首次启动需要十几秒）…");
    init_prefix()?;
    cb(80, "正在创建桌面快捷方式…");
    write_shortcut(&slug, &info.base);
    cb(92, "正在启动程序…");
    launch_app(&slug)?;
    cb(100, "安装完成");
    append_wine_log(&format!("安装 Windows 应用：{}（{} {}）", info.base, info.bits, info.arch));
    Ok(format!("{} 安装完成，已创建桌面快捷方式并启动运行", info.base))
}

fn uninstall_app(slug: &str) -> Result<String, String> {
    let s = slug.trim();
    if s.is_empty() || s.contains('/') || s.contains("..") {
        return Err("应用标识无效".to_string());
    }
    let dir = apps_dir().join(s);
    let conf = desk_dir().join(format!("{}.conf", s));
    let mut removed = 0usize;
    if dir.is_dir() {
        fs::remove_dir_all(&dir).map_err(|e| format!("删除应用文件失败：{}", e))?;
        removed += 1;
    }
    if conf.is_file() {
        let _ = fs::remove_file(&conf);
        removed += 1;
    }
    if removed == 0 {
        return Err(format!("未找到已安装的应用：{}", s));
    }
    append_wine_log(&format!("卸载 Windows 应用：{}", s));
    Ok(format!("已卸载：{}（程序文件与桌面快捷方式已清理）", s))
}

// ───────────────────────────── 图形界面 ─────────────────────────────

#[derive(Clone)]
struct Prog {
    pct: i32,
    msg: String,
    done: bool,
    ok: bool,
    detail: String,
    slug: String,
}

const WIN_W: i32 = 640;
const WIN_H: i32 = 520;

unsafe fn draw_exe_icon(cr: *mut c_void, x: f64, y: f64, s: f64) {
    let r = s * 0.30;
    grad_rrect(cr, x, y, s, s, r, 0xD9CCFF, 0x9C86F0);
    let p = s / 64.0;
    text_c(cr, "EXE", x + s / 2.0, y + s / 2.0 - 1.0 * p, &format!("Noto Sans CJK SC Bold {}px", (13.0 * p).max(9.0).round()), hx(0xFFFFFF, 0.98));
}

unsafe fn draw_button(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, label: &str, hover: bool, primary: bool, disabled: bool) {
    let bg = if disabled {
        hx(0xEADCE4, 1.0)
    } else if primary {
        if hover { hx(0xC9B8FF, 1.0) } else { hx(0xB39CFF, 1.0) }
    } else if hover {
        hx(0xF1ECFF, 1.0)
    } else {
        hx(0xFFFFFF, 0.92)
    };
    let r = h / 2.0;
    fill_rrect(cr, x, y, w, h, r, bg);
    if !primary && !disabled {
        stroke_rrect(cr, x, y, w, h, r, hx(0xDFD4FF, 1.0), 1.0);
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
    info: ExeInfo,
    state: u8, // 0 确认 1 安装中 2 成功 3 失败
    prog: Prog,
    hover: u8,
}

const NOTES: [&str; 5] = [
    "本程序将由 qianyu 内置的 Windows 兼容层（Wine）运行。",
    "点击「安装并运行」后会自动完成：",
    "· 复制程序到用户应用目录 ~/.local/share/qianyu/apps",
    "· 配置兼容环境并在桌面创建快捷方式",
    "· 启动程序（首次启动需要十几秒）；安装后可在桌面右键快捷方式选择「卸载」或「属性」",
];

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, v: &View, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 顶部信息卡
    fill_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(0xF5F1FF, 1.0));
    stroke_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(0xE3DAFF, 0.9), 1.0);
    let ic_x = 44.0;
    let ic_y = 76.0;
    fill_circle(cr, ic_x + 38.0, ic_y + 40.0, 42.0, hx(0xE9E2FF, 0.9));
    draw_exe_icon(cr, ic_x + 12.0, ic_y + 14.0, 52.0);

    let name = if v.info.base.is_empty() { "Windows 程序".to_string() } else { v.info.base.clone() };
    save(cr);
    clip_rect(cr, 148.0, 76.0, wf - 190.0, 34.0);
    text_l(cr, &name, 148.0, 92.0, "Noto Sans CJK SC Bold 18px", hx(INK, 1.0));
    restore(cr);
    let meta = format!("{} Windows 程序（{}） · {} ", v.info.bits, v.info.arch, size_text(v.info.size));
    text_l(cr, &meta, 148.0, 120.0, "Noto Sans CJK SC 12px", hx(INK2, 0.95));
    text_l(cr, "兼容层：qianyu 内置 Wine 9.0（x86 / x64 双架构）", 148.0, 142.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));

    // 说明区
    text_l(cr, "安装说明", 34.0, 198.0, "Noto Sans CJK SC Bold 13px", hx(INK, 0.95));
    let mut y = 224.0;
    for l in NOTES.iter() {
        text_l(cr, l, 34.0, y, "Noto Sans CJK SC 12.5px", hx(INK, 0.86));
        y += 23.0;
    }

    // 进度区
    let bar_x = 34.0;
    let bar_w = wf - 68.0;
    let bar_y = hf - 142.0;
    if v.state != 0 {
        fill_rrect(cr, bar_x, bar_y, bar_w, 14.0, 7.0, hx(0xEDE7FA, 1.0));
        let frac = (v.prog.pct.clamp(0, 100) as f64) / 100.0;
        if frac > 0.0 {
            let fw = (bar_w * frac).max(14.0);
            grad_rrect(cr, bar_x, bar_y, fw, 14.0, 7.0, 0xCFC0FF, 0x9C86F0);
        }
        let pct_txt = format!("{}%", v.prog.pct.clamp(0, 100));
        text_r(cr, &pct_txt, wf - 34.0, bar_y - 16.0, "Noto Sans CJK SC Bold 12px", hx(INK2, 0.95));
        text_l(cr, &v.prog.msg, bar_x, bar_y - 16.0, "Noto Sans CJK SC 12px", hx(INK, 0.9));
    }

    let tip_y = hf - 112.0;
    match v.state {
        2 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xE9E3FF, 1.0));
            text_l(cr, "安装完成，程序正在启动，请稍候…", bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC Medium 12px", hx(0x6A4FC4, 0.98));
        }
        3 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xFFE1E8, 1.0));
            save(cr);
            clip_rect(cr, bar_x + 12.0, tip_y - 12.0, bar_w - 24.0, 30.0);
            text_l(cr, &format!("安装失败：{}", v.prog.detail.replace('\n', " ")), bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC Medium 12px", hx(0xC2456E, 0.98));
            restore(cr);
        }
        0 => {
            let tip = format!("将安装为桌面快捷方式「{}」，可随时右键卸载。", name);
            save(cr);
            clip_rect(cr, bar_x, tip_y - 14.0, bar_w, 34.0);
            text_l(cr, &tip, bar_x, tip_y + 3.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
            restore(cr);
        }
        _ => {}
    }

    // 底部按钮
    let bh = 40.0;
    let by = hf - 58.0;
    match v.state {
        0 => {
            let pw = 148.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            draw_button(cr, sx, by, sw, bh, "取消", v.hover == 2, false, false);
            draw_button(cr, px, by, pw, bh, "安装并运行", v.hover == 1, true, false);
        }
        1 => {
            let pw = 148.0;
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
            let pw = 148.0;
            let sw = 96.0;
            let px = wf - 34.0 - pw;
            let sx = px - 12.0 - sw;
            (Some((px, by, pw, bh)), Some((sx, by, sw, bh)))
        }
        2 | 3 => {
            let pw = 118.0;
            (Some((wf - 34.0 - pw, by, pw, bh)), None)
        }
        _ => (None, None),
    }
}

fn preview(dir: &str) -> i32 {
    let _ = fs::create_dir_all(dir);
    let info = ExeInfo {
        path: "/home/用户/下载/示例工具.exe".to_string(),
        base: "示例工具".to_string(),
        bits: "32 位".to_string(),
        arch: "x86".to_string(),
        size: 3_482_112,
    };
    let states: [(u8, &str, i32, &str); 3] = [
        (0, "confirm", 0, ""),
        (1, "installing", 52, "正在配置兼容环境（首次启动需要十几秒）…"),
        (2, "done", 100, "安装完成"),
    ];
    for (st, name, pct, msg) in states {
        let v = View {
            info: info.clone(),
            state: st,
            prog: Prog { pct, msg: msg.to_string(), done: st == 2, ok: st == 2, detail: String::new(), slug: String::new() },
            hover: if st == 0 { 1 } else { 0 },
        };
        unsafe {
            let surf = with_image(WIN_W, WIN_H, |cr, w, h| {
                let _ = h;
                let ts = TitleState {
                    title: "Windows 应用安装器 — qianyu OS".to_string(),
                    hover: None,
                    maximized: false,
                    focused: true,
                    icon: "files",
                };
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
        println!("qianyu-exe 1.0.0");
        return;
    }
    if args.get(1).map(|s| s == "--cli").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            eprintln!("用法：qianyu-exe --cli <文件.exe>");
            std::process::exit(2);
        };
        let r = install_exe(Path::new(p), |pct, msg| {
            println!("PROGRESS={}|{}", pct, msg);
            let _ = std::io::Write::flush(&mut std::io::stdout());
        });
        match r {
            Ok(sum) => {
                println!("QIANYU_EXE_OK|{}", sum);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("QIANYU_EXE_FAIL|{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--launch").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            eprintln!("用法：qianyu-exe --launch <标识>");
            std::process::exit(2);
        };
        match launch_app(slug) {
            Ok(_) => std::process::exit(0),
            Err(e) => {
                eprintln!("启动失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--uninstall" || s == "-r").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            eprintln!("用法：qianyu-exe --uninstall <标识>");
            std::process::exit(2);
        };
        match uninstall_app(slug) {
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
            eprintln!("用法：qianyu-exe --info <文件.exe>");
            std::process::exit(2);
        };
        match read_exe_info(Path::new(p)) {
            Ok(i) => {
                println!("name={}", i.base);
                println!("bits={}", i.bits);
                println!("arch={}", i.arch);
                println!("size={}", i.size);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("读取失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--preview").unwrap_or(false) {
        let d = args.get(2).cloned().unwrap_or_else(|| "/tmp/qianyu-exe-preview".to_string());
        std::process::exit(preview(&d));
    }

    // 图形界面模式
    let exe_path = args.get(1).cloned().unwrap_or_default();
    let info = match read_exe_info(Path::new(&exe_path)) {
        Ok(i) => i,
        Err(e) => {
            let _ = Command::new("/usr/bin/qianyu-notice").arg("无法打开程序").arg(e.clone()).arg("files").stdin(Stdio::null()).spawn();
            eprintln!("[qianyu-exe] {}", e);
            std::process::exit(1);
        }
    };
    let mut win = match Window::create_app("Windows 应用安装器 — qianyu OS", "qianyu-exe", WIN_W, WIN_H, true, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-exe] 启动界面失败: {}", e);
            std::process::exit(1);
        }
    };
    let mut view = View {
        info: info.clone(),
        state: 0,
        prog: Prog { pct: 0, msg: String::new(), done: false, ok: false, detail: String::new(), slug: String::new() },
        hover: 0,
    };
    let shared: Arc<Mutex<Prog>> = Arc::new(Mutex::new(Prog {
        pct: 0,
        msg: "准备安装…".to_string(),
        done: false,
        ok: false,
        detail: String::new(),
        slug: String::new(),
    }));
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
                view.state = if view.prog.ok { 2 } else { 3 };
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
                                    view.state = 1;
                                    view.prog = Prog { pct: 2, msg: "正在准备…".to_string(), done: false, ok: false, detail: String::new(), slug: String::new() };
                                    if let Ok(mut g) = shared.lock() {
                                        *g = view.prog.clone();
                                    }
                                    let sh = shared.clone();
                                    let path = PathBuf::from(&view.info.path);
                                    std::thread::spawn(move || {
                                        let r = install_exe(&path, |pct, msg| {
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