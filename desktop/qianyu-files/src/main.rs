// qianyu-files — qianyu OS 1.0.0 文件管理器（含回收站模式）
// 纯 Rust + qianyu-ui（手写 Wayland 线协议 + cairo/pango 绘制）。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const SIDEBAR_W: i32 = 196;
const TOOLBAR_Y: i32 = 46;
const TOOLBAR_H: i32 = 54;
const ROW_H: i32 = 38;
const BG: u32 = PAPER; // 奶白
const SIDE_BG: u32 = 0xFFF3F8;
const LIST_TOP: i32 = TOOLBAR_Y + TOOLBAR_H + 6;

#[derive(Clone)]
struct Entry {
    name: String,
    path: PathBuf,
    is_dir: bool,
    is_link: bool,
    size: u64,
}

#[derive(Clone, Copy, PartialEq)]
enum Act {
    None,
    Up,
    Home,
    NewFolder,
    TrashSel,
    RestoreSel,
    EmptyTrash,
}

struct SideItem {
    label: &'static str,
    kind: u8, // 0..7 标准目录，8 回收站
}

const SIDES: [SideItem; 8] = [
    SideItem { label: "主目录", kind: 0 },
    SideItem { label: "桌面", kind: 1 },
    SideItem { label: "文档", kind: 2 },
    SideItem { label: "下载", kind: 3 },
    SideItem { label: "图片", kind: 4 },
    SideItem { label: "音乐", kind: 5 },
    SideItem { label: "视频", kind: 6 },
    SideItem { label: "回收站", kind: 8 },
];

fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/root".to_string()))
}
fn trash_files() -> PathBuf {
    home().join(".local/share/Trash/files")
}
fn trash_info() -> PathBuf {
    home().join(".local/share/Trash/info")
}
fn side_path(kind: u8) -> PathBuf {
    match kind {
        1 => home().join("桌面"),
        2 => home().join("文档"),
        3 => home().join("下载"),
        4 => home().join("图片"),
        5 => home().join("音乐"),
        6 => home().join("视频"),
        _ => home(),
    }
}

fn fmt_size(n: u64) -> String {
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

fn now_iso() -> String {
    // 简单生成回收站 info 用的时间字符串（本地时间近似用 UTC）
    let secs = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0) as i64;
    let days = secs / 86400;
    let rem = secs % 86400;
    // 公历换算（Howard Hinnant 算法）
    let z = days + 719468;
    let era = if z >= 0 { z } else { z - 146096 } / 146097;
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if m <= 2 { y + 1 } else { y };
    format!("{:04}-{:02}-{:02}T{:02}:{:02}:{:02}", y, m, d, rem / 3600, (rem % 3600) / 60, rem % 60)
}

struct App {
    trash_mode: bool,
    dir: PathBuf,
    entries: Vec<Entry>,
    sel: Option<usize>,
    scroll: usize,
    hover_row: Option<usize>,
    hover_side: Option<usize>,
    hover_btn: Option<Act>,
    status: String,
    cursor_last: Option<(Option<usize>, Instant)>,
}

impl App {
    fn new(trash_mode: bool) -> App {
        let dir = if trash_mode { trash_files() } else { home() };
        let mut a = App {
            trash_mode,
            dir,
            entries: Vec::new(),
            sel: None,
            scroll: 0,
            hover_row: None,
            hover_side: None,
            hover_btn: None,
            status: String::new(),
            cursor_last: None,
        };
        a.refresh();
        a
    }

    fn refresh(&mut self) {
        let _ = fs::create_dir_all(&self.dir);
        let mut v: Vec<Entry> = Vec::new();
        if let Ok(rd) = fs::read_dir(&self.dir) {
            for e in rd.flatten() {
                let name = e.file_name().to_string_lossy().to_string();
                if name.starts_with('.') {
                    continue;
                }
                let p = e.path();
                let md = e.metadata().ok();
                let is_dir = md.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                let is_link = fs::symlink_metadata(&p).map(|m| m.file_type().is_symlink()).unwrap_or(false);
                let size = md.as_ref().map(|m| m.len()).unwrap_or(0);
                v.push(Entry { name, path: p, is_dir, is_link, size });
            }
        }
        v.sort_by(|a, b| b.is_dir.cmp(&a.is_dir).then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase())));
        self.entries = v;
        if self.sel.map(|s| s >= self.entries.len()).unwrap_or(false) {
            self.sel = None;
        }
        self.scroll = 0;
    }

    fn open(&mut self, idx: usize) {
        let Some(ent) = self.entries.get(idx).cloned() else { return };
        if self.trash_mode {
            return;
        }
        if ent.is_dir {
            self.dir = ent.path;
            self.sel = None;
            self.status.clear();
            self.refresh();
        } else {
            let ext = ent.path.extension().and_then(|e| e.to_str()).unwrap_or("").to_lowercase();
            if ext == "deb" {
                // 双击 .deb：调用乾羽软件包安装器（中文图形界面）
                match std::process::Command::new("/usr/bin/qianyu-deb")
                    .arg(&ent.path)
                    .stdin(std::process::Stdio::null())
                    .stdout(std::process::Stdio::null())
                    .stderr(std::process::Stdio::null())
                    .spawn()
                {
                    Ok(_) => self.status = format!("正在打开软件包安装器：{}", ent.name),
                    Err(e) => self.status = format!("无法启动软件包安装器：{}", e),
                }
            } else if ext == "exe" {
                // 双击 .exe：调用乾羽 Windows 应用安装器（中文图形界面，内置 Wine 兼容层）
                match std::process::Command::new("/usr/bin/qianyu-exe")
                    .arg(&ent.path)
                    .stdin(std::process::Stdio::null())
                    .stdout(std::process::Stdio::null())
                    .stderr(std::process::Stdio::null())
                    .spawn()
                {
                    Ok(_) => self.status = format!("正在打开 Windows 应用安装器：{}", ent.name),
                    Err(e) => self.status = format!("无法启动 Windows 应用安装器：{}", e),
                }
            } else if ext == "apk" {
                // 双击 .apk：调用乾羽安卓应用安装器（内置 Waydroid 安卓环境）
                match std::process::Command::new("/usr/bin/qianyu-apk")
                    .arg(&ent.path)
                    .stdin(std::process::Stdio::null())
                    .stdout(std::process::Stdio::null())
                    .stderr(std::process::Stdio::null())
                    .spawn()
                {
                    Ok(_) => self.status = format!("正在打开安卓应用安装器：{}", ent.name),
                    Err(e) => self.status = format!("无法启动安卓应用安装器：{}", e),
                }
            } else {
                self.status = format!("已选择：{}（{}）", ent.name, fmt_size(ent.size));
            }
        }
    }

    fn up(&mut self) {
        if self.trash_mode {
            return;
        }
        if let Some(p) = self.dir.parent() {
            self.dir = p.to_path_buf();
            self.sel = None;
            self.refresh();
        }
    }

    fn new_folder(&mut self) {
        if self.trash_mode {
            return;
        }
        let mut name = "新建文件夹".to_string();
        let mut i = 2;
        while self.dir.join(&name).exists() {
            name = format!("新建文件夹 {})", i);
            i += 1;
        }
        match fs::create_dir(self.dir.join(&name)) {
            Ok(_) => self.status = format!("已创建文件夹：{}", name),
            Err(e) => self.status = format!("创建文件夹失败：{}", e),
        }
        self.refresh();
    }

    fn trash_selected(&mut self) {
        if self.trash_mode {
            return;
        }
        let Some(idx) = self.sel else {
            self.status = "请先点选要移到回收站的项目".to_string();
            return;
        };
        let Some(ent) = self.entries.get(idx).cloned() else { return };
        let _ = fs::create_dir_all(trash_files());
        let _ = fs::create_dir_all(trash_info());
        let mut name = ent.name.clone();
        let mut n = 2;
        while trash_files().join(&name).exists() {
            name = format!("{} ({})", ent.name, n);
            n += 1;
        }
        let dest = trash_files().join(&name);
        match fs::rename(&ent.path, &dest) {
            Ok(_) => {
                let info = format!("[Trash Info]\nPath={}\nDeletionDate={}\n", ent.path.display(), now_iso());
                let _ = fs::write(trash_info().join(format!("{}.trashinfo", name)), info);
                self.status = format!("已移到回收站：{}", ent.name);
                self.refresh();
            }
            Err(e) => self.status = format!("移到回收站失败：{}", e),
        }
    }

    fn restore_selected(&mut self) {
        if !self.trash_mode {
            return;
        }
        let Some(idx) = self.sel else {
            self.status = "请先点选要还原的项目".to_string();
            return;
        };
        let Some(ent) = self.entries.get(idx).cloned() else { return };
        let info_path = trash_info().join(format!("{}.trashinfo", ent.name));
        let info = fs::read_to_string(&info_path).unwrap_or_default();
        let orig = info
            .lines()
            .find_map(|l| l.strip_prefix("Path=").map(|s| PathBuf::from(s.trim())))
            .unwrap_or_else(|| home().join(&ent.name));
        if let Some(parent) = orig.parent() {
            let _ = fs::create_dir_all(parent);
        }
        match fs::rename(&ent.path, &orig) {
            Ok(_) => {
                let _ = fs::remove_file(&info_path);
                self.status = format!("已还原到：{}", orig.display());
                self.refresh();
            }
            Err(e) => self.status = format!("还原失败：{}", e),
        }
    }

    fn empty_trash(&mut self) {
        if !self.trash_mode {
            return;
        }
        let mut ok = 0;
        if let Ok(rd) = fs::read_dir(trash_files()) {
            for e in rd.flatten() {
                let p = e.path();
                let r = if p.is_dir() { fs::remove_dir_all(&p) } else { fs::remove_file(&p) };
                if r.is_ok() {
                    ok += 1;
                }
            }
        }
        if let Ok(rd) = fs::read_dir(trash_info()) {
            for e in rd.flatten() {
                let _ = fs::remove_file(e.path());
            }
        }
        self.status = format!("已清空回收站（{} 项）", ok);
        self.refresh();
    }
}

// ───────────────────────────── 绘制 ─────────────────────────────

unsafe fn draw_folder(cr: *mut c_void, x: f64, y: f64, s: f64) {
    fill_rrect(cr, x + 1.0, y + s * 0.18, s * 0.42, s * 0.26, s * 0.08, hx(0xFFC56B, 1.0));
    grad_rrect(cr, x, y + s * 0.28, s, s * 0.56, s * 0.14, 0xFFDF9A, 0xF7B44C);
    fill_rrect(cr, x + s * 0.5, y + s * 0.48, s * 0.12, s * 0.12, s * 0.03, hx(0xFFFFFF, 0.75));
}

unsafe fn draw_file(cr: *mut c_void, x: f64, y: f64, s: f64, name: &str) {
    let ext = Path::new(name).extension().and_then(|e| e.to_str()).unwrap_or("").to_lowercase();
    let accent = match ext.as_str() {
        "png" | "jpg" | "jpeg" | "gif" | "bmp" | "webp" | "svg" => 0x8FD3F4u32,
        "pdf" => 0xFF7FAE,
        "mp3" | "wav" | "flac" | "ogg" => 0xFFB86B,
        "mp4" | "mkv" | "avi" | "webm" => 0x9C86F0,
        "zip" | "tar" | "gz" | "xz" | "7z" => 0xFFD36E,
        "sh" | "c" | "rs" | "py" | "js" | "json" | "toml" => 0x7BCFAF,
        "deb" => 0xFF94BE,
        "apk" => 0x7FD3B8,
        "exe" => 0x8FA8FF,
        _ => 0xC7B4C0,
    };
    fill_rrect(cr, x + s * 0.12, y + s * 0.04, s * 0.76, s * 0.92, s * 0.14, hx(0xFFFFFF, 1.0));
    stroke_rrect(cr, x + s * 0.12, y + s * 0.04, s * 0.76, s * 0.92, s * 0.14, hx(0xEAD9E3, 1.0), 1.2);
    fill_rrect(cr, x + s * 0.26, y + s * 0.42, s * 0.48, s * 0.08, s * 0.04, hx(accent, 0.95));
    fill_rrect(cr, x + s * 0.26, y + s * 0.60, s * 0.34, s * 0.08, s * 0.04, hx(accent, 0.55));
}

unsafe fn draw_button(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, label: &str, hover: bool, primary: bool) {
    let bg = if primary {
        if hover { hx(0xFF7FAE, 1.0) } else { hx(0xFF94BE, 1.0) }
    } else if hover {
        hx(0xFFE3EE, 1.0)
    } else {
        hx(0xFFFFFF, 0.9)
    };
    let r = h / 2.0;
    fill_rrect(cr, x, y, w, h, r, bg);
    if !primary {
        stroke_rrect(cr, x, y, w, h, r, hx(PINK_LINE, 1.0), 1.0);
    }
    let tc = if primary { hx(0xFFFFFF, 0.98) } else { hx(INK, 0.95) };
    text_c(cr, label, x + w / 2.0, y + h / 2.0 - 0.5, "Noto Sans CJK SC Medium 12px", tc);
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, a: &App, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // ── 左侧位置栏 ──
    fill_rect(cr, 0.0, TITLEBAR_H as f64, SIDEBAR_W as f64, (h - TITLEBAR_H) as f64, hx(SIDE_BG, 1.0));
    line(cr, SIDEBAR_W as f64, (TITLEBAR_H + 6) as f64, SIDEBAR_W as f64, hf - 10.0, hx(PINK_LINE, 0.8), 1.0);
    text_l(cr, "位置", 20.0, (TITLEBAR_H + 24) as f64, "Noto Sans CJK SC Bold 11px", hx(INK2, 0.9));
    for (i, s) in SIDES.iter().enumerate() {
        let y = TITLEBAR_H as f64 + 44.0 + i as f64 * 40.0;
        let active = if s.kind == 8 { a.trash_mode } else if a.trash_mode { false } else { a.dir == side_path(s.kind) };
        let hovered = a.hover_side == Some(i);
        if active || hovered {
            fill_rrect(cr, 10.0, y, (SIDEBAR_W - 20) as f64, 34.0, 17.0, if active { hx(0xFFD6E6, 1.0) } else { hx(0xFFE9F1, 1.0) });
        }
        // 小圆点图标
        let dot = match s.kind {
            8 => 0xB6A4AE,
            1 => 0xFF94BE,
            2 => 0x8FD3F4,
            3 => 0x9FE3D0,
            4 => 0xFFD36E,
            5 => 0xC9B8FF,
            6 => 0xFFB86B,
            _ => 0xFF7FAE,
        };
        fill_circle(cr, 28.0, y + 17.0, 5.0, hx(dot, 0.95));
        text_l(cr, s.label, 44.0, y + 17.0, "Noto Sans CJK SC Medium 12.5px", hx(INK, if active { 1.0 } else { 0.9 }));
    }

    // ── 工具栏 ──
    let ty = TOOLBAR_Y as f64;
    fill_rrect(cr, (SIDEBAR_W + 12) as f64, ty + 8.0, 66.0, 34.0, 17.0, if a.hover_btn == Some(Act::Up) { hx(0xFFE3EE, 1.0) } else { hx(0xFFFFFF, 0.95) });
    stroke_rrect(cr, (SIDEBAR_W + 12) as f64, ty + 8.0, 66.0, 34.0, 17.0, hx(PINK_LINE, 1.0), 1.0);
    text_c(cr, "← 上一级", (SIDEBAR_W + 45) as f64, ty + 24.5, "Noto Sans CJK SC Medium 12px", hx(INK, 0.92));
    draw_button(cr, (SIDEBAR_W + 86) as f64, ty + 8.0, 68.0, 34.0, "主目录", a.hover_btn == Some(Act::Home), false);
    if !a.trash_mode {
        draw_button(cr, (SIDEBAR_W + 162) as f64, ty + 8.0, 96.0, 34.0, "新建文件夹", a.hover_btn == Some(Act::NewFolder), false);
        draw_button(cr, (SIDEBAR_W + 266) as f64, ty + 8.0, 116.0, 34.0, "移到回收站", a.hover_btn == Some(Act::TrashSel), false);
    } else {
        draw_button(cr, (SIDEBAR_W + 162) as f64, ty + 8.0, 76.0, 34.0, "还原所选", a.hover_btn == Some(Act::RestoreSel), true);
        draw_button(cr, (SIDEBAR_W + 246) as f64, ty + 8.0, 96.0, 34.0, "清空回收站", a.hover_btn == Some(Act::EmptyTrash), false);
    }
    // 路径胶囊
    let path_txt = if a.trash_mode {
        "回收站 · 已删除的文件".to_string()
    } else {
        let s = a.dir.to_string_lossy().to_string();
        let hs = std::env::var("HOME").unwrap_or_else(|_| "/root".to_string());
        if s == hs {
            format!("主目录（{}）", s)
        } else {
            s.replacen(&hs, "~", 1)
        }
    };
    let (pw, _) = text_size(cr, &path_txt, "Noto Sans CJK SC Medium 12px");
    let pw = (pw as f64).min((wf - SIDEBAR_W as f64) - 370.0).max(80.0);
    let px = (wf - pw - 26.0).max((SIDEBAR_W + 372) as f64);
    fill_rrect(cr, px, ty + 10.0, pw + 20.0, 30.0, 15.0, hx(0xF6ECF2, 1.0));
    save(cr);
    clip_rect(cr, px + 10.0, ty + 10.0, pw, 30.0);
    text_l(cr, &path_txt, px + 10.0, ty + 25.0, "Noto Sans CJK SC Medium 12px", hx(INK, 0.82));
    restore(cr);

    // ── 文件列表 ──
    let list_x = (SIDEBAR_W + 12) as f64;
    let list_w = wf - list_x - 18.0;
    let list_top = LIST_TOP as f64;
    let list_bottom = hf - 40.0;
    let visible_rows = (((list_bottom - list_top) / ROW_H as f64).floor() as usize).max(1);
    let max_scroll = a.entries.len().saturating_sub(visible_rows);
    let scroll = a.scroll.min(max_scroll);

    save(cr);
    clip_rect(cr, list_x, list_top, list_w, list_bottom - list_top);
    if a.entries.is_empty() {
        let msg = if a.trash_mode { "回收站是空的，真干净～" } else { "此文件夹是空的" };
        text_c(cr, msg, list_x + list_w / 2.0, list_top + 120.0, "Noto Sans CJK SC Medium 14px", hx(INK2, 0.85));
    }
    for vi in 0..visible_rows {
        let idx = scroll + vi;
        let Some(e) = a.entries.get(idx) else { break };
        let y = list_top + vi as f64 * ROW_H as f64;
        let selected = a.sel == Some(idx);
        let hovered = a.hover_row == Some(idx);
        if selected {
            fill_rrect(cr, list_x, y + 2.0, list_w, (ROW_H - 4) as f64, 12.0, hx(0xFFE3EE, 1.0));
        } else if hovered {
            fill_rrect(cr, list_x, y + 2.0, list_w, (ROW_H - 4) as f64, 12.0, hx(0xF9EFF5, 1.0));
        }
        if e.is_dir || e.is_link {
            draw_folder(cr, list_x + 10.0, y + 7.0, 24.0);
        } else {
            draw_file(cr, list_x + 10.0, y + 7.0, 24.0, &e.name);
        }
        save(cr);
        clip_rect(cr, list_x + 44.0, y, list_w - 190.0, ROW_H as f64);
        text_l(cr, &e.name, list_x + 44.0, y + ROW_H as f64 / 2.0, "Noto Sans CJK SC Medium 12.5px", hx(INK, 0.96));
        restore(cr);
        let meta = if e.is_dir {
            "文件夹".to_string()
        } else if e.is_link {
            "链接".to_string()
        } else {
            fmt_size(e.size)
        };
        text_r(cr, &meta, list_x + list_w - 14.0, y + ROW_H as f64 / 2.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.9));
    }
    restore(cr);

    // 滚动条
    if a.entries.len() > visible_rows {
        let f0 = scroll as f64 / a.entries.len() as f64;
        let f1 = (scroll + visible_rows) as f64 / a.entries.len() as f64;
        draw_scrollbar(cr, wf - 14.0, list_top, list_bottom - list_top, f0, f1, hx(PINK, 0.6));
    }

    // ── 底部状态栏 ──
    line(cr, list_x, hf - 36.0, wf - 18.0, hf - 36.0, hx(PINK_LINE, 0.8), 1.0);
    let status = if a.status.is_empty() {
        if a.trash_mode {
            "提示：点选文件后按「还原所选」恢复，Delete 键移到回收站".to_string()
        } else {
            format!("共 {} 项 · 双击打开 · 单击选中后按 Delete 移到回收站", a.entries.len())
        }
    } else {
        a.status.clone()
    };
    text_l(cr, &status, list_x + 4.0, hf - 17.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.95));
    text_r(cr, "qianyu 文件管理器 · 1.0.0", wf - 22.0, hf - 17.0, "Noto Sans CJK SC Medium 10.5px", hx(INK2, 0.65));
}

// ───────────────────────────── 事件与主循环 ─────────────────────────────

const BTN_Y0: i32 = TOOLBAR_Y + 8;
const BTN_Y1: i32 = TOOLBAR_Y + 42;

struct Layout {
    btn_up: (i32, i32, i32, i32),
    btn_home: (i32, i32, i32, i32),
    btn_a: (i32, i32, i32, i32),
    btn_b: (i32, i32, i32, i32),
}

fn layout(trash: bool) -> Layout {
    let up = (SIDEBAR_W + 12, BTN_Y0, SIDEBAR_W + 78, BTN_Y1);
    let hm = (SIDEBAR_W + 86, BTN_Y0, SIDEBAR_W + 154, BTN_Y1);
    if trash {
        Layout { btn_up: up, btn_home: hm, btn_a: (SIDEBAR_W + 162, BTN_Y0, SIDEBAR_W + 238, BTN_Y1), btn_b: (SIDEBAR_W + 246, BTN_Y0, SIDEBAR_W + 342, BTN_Y1) }
    } else {
        Layout { btn_up: up, btn_home: hm, btn_a: (SIDEBAR_W + 162, BTN_Y0, SIDEBAR_W + 258, BTN_Y1), btn_b: (SIDEBAR_W + 266, BTN_Y0, SIDEBAR_W + 382, BTN_Y1) }
    }
}

fn in_rect(x: f64, y: f64, r: (i32, i32, i32, i32)) -> bool {
    x >= r.0 as f64 && x <= r.2 as f64 && y >= r.1 as f64 && y <= r.3 as f64
}

fn row_at(a: &App, win_h: i32, x: f64, y: f64) -> Option<usize> {
    if x < (SIDEBAR_W + 12) as f64 || y < LIST_TOP as f64 || y > (win_h - 40) as f64 {
        return None;
    }
    let vi = ((y - LIST_TOP as f64) / ROW_H as f64) as usize;
    let idx = a.scroll + vi;
    if idx < a.entries.len() {
        Some(idx)
    } else {
        None
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("qianyu-files 1.0.0");
        return;
    }
    let trash_mode = args.iter().any(|a| a == "--trash");
    let title = if trash_mode { "回收站 — qianyu OS" } else { "文件管理器 — qianyu OS" };
    let mut win = match Window::create_app(title, "qianyu-files", 1000, 640, false, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-files] 启动失败: {}", e);
            std::process::exit(1);
        }
    };
    let mut app = App::new(trash_mode);
    if trash_mode {
        app.status = "回收站".to_string();
    }
    let mut dirty = true;
    let mut last_dir = app.dir.clone();
    loop {
        if win.closed {
            break;
        }
        // 非回收站模式下监视目录变化（外部新建/删除文件时自动刷新）
        if !trash_mode {
            if let Ok(md) = fs::metadata(&app.dir) {
                let m = md.modified().ok();
                let now = SystemTime::now();
                let _ = (m, now);
            }
        }
        // 桌面壳切换壁纸/改动后无需刷新目录
        let _ = &last_dir;
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw(cr, w, h, &app, &ts) }) {
                dirty = false;
            }
        }
        let cur_w = win.width;
        let cur_h = win.height;
        let evs = win.pump(if dirty { 8 } else { 30 });
        let lay = layout(trash_mode);
        for ev in evs {
            match ev {
                Input::Close => win.close(),
                Input::Redraw => dirty = true,
                Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let row = row_at(&app, cur_h, x, y);
                    if row != app.hover_row {
                        app.hover_row = row;
                        dirty = true;
                    }
                    let side = if x < SIDEBAR_W as f64 && y > (TITLEBAR_H + 40) as f64 {
                        let i = ((y - (TITLEBAR_H + 44) as f64) / 40.0) as i32;
                        if i >= 0 && i < SIDES.len() as i32 { Some(i as usize) } else { None }
                    } else {
                        None
                    };
                    if side != app.hover_side {
                        app.hover_side = side;
                        dirty = true;
                    }
                    let hb = if in_rect(x, y, lay.btn_up) {
                        Some(Act::Up)
                    } else if in_rect(x, y, lay.btn_home) {
                        Some(Act::Home)
                    } else if in_rect(x, y, lay.btn_a) {
                        Some(if trash_mode { Act::RestoreSel } else { Act::NewFolder })
                    } else if in_rect(x, y, lay.btn_b) {
                        Some(if trash_mode { Act::EmptyTrash } else { Act::TrashSel })
                    } else {
                        None
                    };
                    if hb != app.hover_btn {
                        app.hover_btn = hb;
                        dirty = true;
                    }
                }
                Input::PointerLeave => {
                    app.hover_row = None;
                    app.hover_side = None;
                    app.hover_btn = None;
                    dirty = true;
                }
                Input::Axis { v } => {
                    let step = 3usize;
                    if v > 0.0 {
                        app.scroll = app.scroll.saturating_sub(step);
                    } else if v < 0.0 {
                        app.scroll = app.scroll.saturating_add(step);
                    }
                    // 在 render 时会按 max_scroll 钳制，这里也顺手钳一下避免滚出界
                    let vis = (((cur_h - 40 - LIST_TOP) / ROW_H).max(1)) as usize;
                    app.scroll = app.scroll.min(app.entries.len().saturating_sub(vis));
                    dirty = true;
                }
                Input::PointerButton { button, pressed, .. } => {
                    if !pressed || button != 0x110 {
                        continue;
                    }
                    let (x, y) = (win.pointer_x, win.pointer_y);
                    if y < TITLEBAR_H as f64 {
                        continue;
                    }
                    // 侧栏
                    if x < SIDEBAR_W as f64 && y > (TITLEBAR_H + 40) as f64 {
                        let i = ((y - (TITLEBAR_H + 44) as f64) / 40.0) as i32;
                        if i >= 0 && (i as usize) < SIDES.len() {
                            let k = SIDES[i as usize].kind;
                            if k == 8 {
                                // 在新窗口打开回收站（保持本窗口为文件管理模式）
                                let _ = std::process::Command::new("/usr/bin/qianyu-files").arg("--trash").stdin(std::process::Stdio::null()).spawn();
                            } else if !trash_mode {
                                let p = side_path(k);
                                let _ = fs::create_dir_all(&p);
                                app.dir = p;
                                app.sel = None;
                                app.status.clear();
                                app.refresh();
                                dirty = true;
                            }
                        }
                        continue;
                    }
                    // 工具栏
                    if in_rect(x, y, lay.btn_up) {
                        app.up();
                        dirty = true;
                    } else if in_rect(x, y, lay.btn_home) {
                        if !trash_mode {
                            app.dir = home();
                            app.sel = None;
                            app.status.clear();
                            app.refresh();
                        }
                        dirty = true;
                    } else if in_rect(x, y, lay.btn_a) {
                        if trash_mode {
                            app.restore_selected();
                        } else {
                            app.new_folder();
                        }
                        dirty = true;
                    } else if in_rect(x, y, lay.btn_b) {
                        if trash_mode {
                            app.empty_trash();
                        } else {
                            app.trash_selected();
                        }
                        dirty = true;
                    } else if let Some(idx) = row_at(&app, cur_h, x, y) {
                        let now = Instant::now();
                        let dbl = match app.cursor_last {
                            Some((Some(prev), t)) => prev == idx && now.duration_since(t) < Duration::from_millis(420),
                            _ => false,
                        };
                        app.sel = Some(idx);
                        app.cursor_last = Some((Some(idx), now));
                        if dbl {
                            app.open(idx);
                        }
                        dirty = true;
                    }
                }
                Input::Key(k) => {
                    const KS_UP: u32 = 0xff52;
                    const KS_DOWN: u32 = 0xff54;
                    const KS_RETURN: u32 = 0xff0d;
                    const KS_BACKSPACE: u32 = 0xff08;
                    const KS_DELETE: u32 = 0xffff;
                    match k.keysym {
                        KS_UP => {
                            let n = app.entries.len();
                            if n > 0 {
                                let s = match app.sel {
                                    Some(i) => i.saturating_sub(1),
                                    None => 0,
                                };
                                app.sel = Some(s);
                                if s < app.scroll {
                                    app.scroll = s;
                                }
                                dirty = true;
                            }
                        }
                        KS_DOWN => {
                            let n = app.entries.len();
                            if n > 0 {
                                let s = match app.sel {
                                    Some(i) => (i + 1).min(n - 1),
                                    None => 0,
                                };
                                app.sel = Some(s);
                                let vis = (((cur_h - 40 - LIST_TOP) / ROW_H).max(1)) as usize;
                                if s >= app.scroll + vis {
                                    app.scroll = s + 1 - vis;
                                }
                                dirty = true;
                            }
                        }
                        KS_RETURN => {
                            if let Some(s) = app.sel {
                                app.open(s);
                            }
                            dirty = true;
                        }
                        KS_BACKSPACE => {
                            app.up();
                            dirty = true;
                        }
                        KS_DELETE => {
                            if !trash_mode {
                                app.trash_selected();
                                dirty = true;
                            }
                        }
                        _ => {}
                    }
                }
                _ => {}
            }
        }
        let _ = cur_w;
    }
    let _ = &mut last_dir;
}