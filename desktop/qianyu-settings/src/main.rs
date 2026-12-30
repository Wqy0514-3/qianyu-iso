// qianyu-settings — qianyu OS 1.0.0 系统设置
// 全中文、现代可爱简约：外观（壁纸切换）/ 输入法（开源可换）/ 环境变量 / 系统模块 / 关于本系统 / 开源软件。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::path::PathBuf;

const SIDEBAR_W: i32 = 208;
const BG: u32 = PAPER;
const SIDE_BG: u32 = 0xFFF3F8;
const CONTENT_X: f64 = (SIDEBAR_W + 16) as f64;

const SIDES: [&str; 6] = ["外观", "输入法", "环境变量", "系统模块", "关于本系统", "开源软件"];

struct WLine {
    kind: u8, // 0 标题 1 小标题 2 正文 3 强调 4 空行
    text: String,
}

struct Page {
    lines: Vec<WLine>,
}

fn add_lines(cr: *mut c_void, out: &mut Vec<WLine>, kind: u8, text: &str, max_w: f64) {
    let font = match kind {
        0 => "Noto Sans CJK SC Bold 18px",
        1 => "Noto Sans CJK SC Bold 14px",
        2 => "Noto Sans CJK SC 13px",
        3 => "Noto Sans CJK SC Medium 13px",
        _ => "Noto Sans CJK SC 13px",
    };
    unsafe {
        for t in wrap_lines(cr, text, font, max_w) {
            out.push(WLine { kind, text: t });
        }
    }
}

fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/root".to_string()))
}

fn wallpaper_index() -> usize {
    let p = home().join(".config/qianyu/wallpaper");
    fs::read_to_string(p).ok().and_then(|s| s.trim().parse::<usize>().ok()).map(|v| v % 3).unwrap_or(0)
}

fn set_wallpaper(i: usize) {
    let dir = home().join(".config/qianyu");
    let _ = fs::create_dir_all(&dir);
    let _ = fs::write(dir.join("wallpaper"), format!("{}\n", i % 3));
}

fn input_method() -> String {
    fs::read_to_string(home().join(".config/qianyu/input-method")).map(|s| s.trim().to_string()).unwrap_or_else(|_| "fcitx5".to_string())
}

fn set_input_method(s: &str) {
    let dir = home().join(".config/qianyu");
    let _ = fs::create_dir_all(&dir);
    let _ = fs::write(dir.join("input-method"), format!("{}\n", s));
}

fn build_pages(cr: *mut c_void, max_w: f64) -> Vec<Page> {
    let mut pages: Vec<Page> = Vec::new();

    // 0 外观（文字部分；壁纸卡片另行绘制）
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "外观与壁纸", max_w);
        add_lines(cr, &mut l, 2, "选择一套桌面壁纸。单击卡片后桌面会立即切换，无需重启。", max_w);
        pages.push(Page { lines: l });
    }

    // 1 输入法
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "开源中文输入法", max_w);
        add_lines(cr, &mut l, 2, "系统使用开源的 fcitx5 中文输入法。你也可以随时更换为其他开源输入法，设置会保存到 ~/.config/qianyu/input-method，下次进入桌面生效。", max_w);
        pages.push(Page { lines: l });
    }

    // 2 环境变量
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "环境变量", max_w);
        add_lines(cr, &mut l, 2, "qianyu 支持三级环境变量配置，优先级从低到高：", max_w);
        add_lines(cr, &mut l, 3, "① 系统级：/etc/qianyu/env.d/*.sh（以 .sh 结尾的文件会被逐个加载）", max_w);
        add_lines(cr, &mut l, 3, "② 用户级：~/.qianyu/env.sh", max_w);
        add_lines(cr, &mut l, 3, "③ 会话内手动设置（在终端里 export 后对当前会话生效）", max_w);
        add_lines(cr, &mut l, 4, "", max_w);
        let env_dir = PathBuf::from("/etc/qianyu/env.d");
        let mut sys_files: Vec<String> = fs::read_dir(&env_dir)
            .map(|rd| rd.flatten().map(|e| e.file_name().to_string_lossy().to_string()).filter(|n| n.ends_with(".sh")).collect())
            .unwrap_or_default();
        sys_files.sort();
        let sys_txt = if sys_files.is_empty() {
            "（当前还没有自定义文件，可自行创建 /etc/qianyu/env.d/my.sh）".to_string()
        } else {
            sys_files.join("、")
        };
        add_lines(cr, &mut l, 1, &format!("当前系统级环境变量文件：{}", sys_txt), max_w);
        let user_env = home().join(".qianyu/env.sh");
        add_lines(cr, &mut l, 1, &format!("用户级环境变量文件：{}（{}）", user_env.display(), if user_env.exists() { "已存在" } else { "未创建，可自行新建" }), max_w);
        add_lines(cr, &mut l, 4, "", max_w);
        add_lines(cr, &mut l, 2, "本次桌面会话中的关键环境变量：", max_w);
        for key in ["XDG_SESSION_TYPE", "XDG_CURRENT_DESKTOP", "LANG", "WLR_RENDERER", "MOZ_ENABLE_WAYLAND", "PATH"] {
            let v = std::env::var(key).unwrap_or_else(|_| "（未设置）".to_string());
            add_lines(cr, &mut l, 3, &format!("{} = {}", key, v), max_w);
        }
        pages.push(Page { lines: l });
    }

    // 3 系统模块
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "系统模块", max_w);
        add_lines(cr, &mut l, 2, "qianyu 按功能划分为多个独立模块，位于 /etc/qianyu/modules，便于后期维护与按需扩展。", max_w);
        add_lines(cr, &mut l, 4, "", max_w);
        let mut mods: Vec<(String, String, String)> = Vec::new();
        if let Ok(rd) = fs::read_dir("/etc/qianyu/modules") {
            for e in rd.flatten() {
                let p = e.path();
                if !p.is_dir() {
                    continue;
                }
                let meta = fs::read_to_string(p.join("meta")).unwrap_or_default();
                let mut name = e.file_name().to_string_lossy().to_string();
                let mut desc = String::new();
                let mut ver = "1.0.0".to_string();
                for line in meta.lines() {
                    if let Some(v) = line.strip_prefix("NAME=") {
                        name = v.to_string();
                    } else if let Some(v) = line.strip_prefix("DESC=") {
                        desc = v.to_string();
                    } else if let Some(v) = line.strip_prefix("VERSION=") {
                        ver = v.to_string();
                    }
                }
                mods.push((name, desc, ver));
            }
        }
        mods.sort();
        if mods.is_empty() {
            add_lines(cr, &mut l, 2, "（未发现模块元数据 /etc/qianyu/modules/*/meta）", max_w);
        }
        for (n, d, v) in mods {
            add_lines(cr, &mut l, 1, &format!("● {}   v{}", n, v), max_w);
            if !d.is_empty() {
                add_lines(cr, &mut l, 2, &format!("    {}", d), max_w);
            }
        }
        pages.push(Page { lines: l });
    }

    // 4 关于本系统
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "关于本系统", max_w);
        add_lines(cr, &mut l, 1, "qianyu OS 1.0.0", max_w);
        add_lines(cr, &mut l, 2, "qianyu OS 1.0.0 是由 蒙阴乾羽网络科技有限公司 自主研发的 Linux 桌面操作系统，采用从零构建的 Linux From Scratch 12.2（systemd）路线，搭载 Linux 6.8.12-qianyu 内核，界面全面中文化，现代可爱简约。", max_w);
        add_lines(cr, &mut l, 4, "", max_w);
        add_lines(cr, &mut l, 1, "出品公司", max_w);
        add_lines(cr, &mut l, 3, "蒙阴乾羽网络科技有限公司", max_w);
        add_lines(cr, &mut l, 2, "联系邮箱：qy@qycn.cc", max_w);
        add_lines(cr, &mut l, 2, "官方网站：qy69.cn（https://qy69.cn）", max_w);
        add_lines(cr, &mut l, 4, "", max_w);
        let kver = fs::read_to_string("/proc/sys/kernel/osrelease").unwrap_or_else(|_| "6.8.12-qianyu".to_string());
        add_lines(cr, &mut l, 1, &format!("系统信息：qianyu OS 1.0.0 · 内核 {}", kver.trim()), max_w);
        add_lines(cr, &mut l, 2, "免密码、免登录：系统不强制开机与日常操作输入密码，把选择权留给用户；不向任何第三方服务器发送数据。", max_w);
        add_lines(cr, &mut l, 2, "系统介绍与使用教程位于 /usr/share/qianyu/docs，可被本机 Agent 直接读取。", max_w);
        pages.push(Page { lines: l });
    }

    // 5 开源软件
    {
        let mut l = Vec::new();
        add_lines(cr, &mut l, 0, "开源软件与许可协议", max_w);
        add_lines(cr, &mut l, 2, "qianyu OS 基于众多优秀的开源软件构建，感谢所有开源贡献者（以下为本系统使用的全部主要开源组件）：", max_w);
        let list: [(&str, &str); 24] = [
            ("Linux 内核 6.8.12", "GPL-2.0"),
            ("Linux From Scratch 12.2 构建体系", "MIT"),
            ("systemd", "LGPL-2.1"),
            ("GNU C Library（glibc）", "LGPL-2.1"),
            ("GCC / binutils", "GPL-3.0"),
            ("Wayland 协议与 libwayland", "MIT"),
            ("wlroots 0.18", "MIT"),
            ("labwc 0.8.3 窗口管理器", "GPL-2.0"),
            ("cairo 图形库", "LGPL-2.1 / MPL-1.1"),
            ("Pango 文字排版库", "LGPL-2.1"),
            ("GLib / GObject", "LGPL-2.1"),
            ("HarfBuzz 文字塑形库", "MIT"),
            ("FreeType 字体渲染库", "FTL / GPL-2.0"),
            ("fontconfig", "MIT"),
            ("libxkbcommon 键盘映射库", "MIT"),
            ("Mesa 图形驱动（llvmpipe / svga）", "MIT"),
            ("libdrm / libinput / seatd", "MIT"),
            ("Noto Sans CJK / Noto Color Emoji 字体", "SIL OFL-1.1"),
            ("Firefox 火狐浏览器", "MPL-2.0"),
            ("Wine Windows 兼容层", "LGPL-2.1"),
            ("Waydroid 安卓容器环境", "GPL-3.0"),
            ("fcitx5 输入法框架", "LGPL-2.1"),
            ("Rime 中州韵输入法引擎", "BSD-3-Clause"),
            ("Rust 工具链（自研组件构建）", "MIT / Apache-2.0"),
        ];
        add_lines(cr, &mut l, 4, "", max_w);
        for (name, lic) in list {
            add_lines(cr, &mut l, 3, &format!("{}  —  {}", name, lic), max_w);
        }
        pages.push(Page { lines: l });
    }
    pages
}

unsafe fn draw_wallpapers(cr: *mut c_void, y0: f64, cur: usize, hover: Option<usize>, content_w: f64) {
    let names = ["莓粉晨光", "薄荷晴空", "暮光葡萄"];
    let cw = ((content_w - 48.0 - 32.0) / 3.0).min(220.0);
    for i in 0..3 {
        let x = CONTENT_X + 24.0 + i as f64 * (cw + 16.0);
        let y = y0 + 96.0;
        let h = 120.0;
        let selected = cur == i;
        // 卡片外壳
        fill_rrect(cr, x - 6.0, y - 6.0, cw + 12.0, h + 44.0, 18.0, if selected { hx(0xFFE3EE, 1.0) } else if hover == Some(i) { hx(0xFBF0F6, 1.0) } else { hx(0xFFFFFF, 0.92) });
        stroke_rrect(cr, x - 6.0, y - 6.0, cw + 12.0, h + 44.0, 18.0, if selected { hx(PINK, 1.0) } else { hx(PINK_LINE, 0.8) }, if selected { 2.2 } else { 1.0 });
        // 壁纸缩略图
        save(cr);
        clip_rrect(cr, x, y, cw, h, 12.0);
        match i {
            0 => {
                grad_rrect(cr, x, y, cw, h, 0.0, 0xFFE4EF, 0xE6F0FF);
                fill_circle(cr, x + cw * 0.78, y + h * 0.30, h * 0.34, hx(0xFFC6DC, 0.75));
                fill_circle(cr, x + cw * 0.62, y + h * 0.22, h * 0.16, hx(0xFFE9B8, 0.9));
                grad_rrect(cr, x, y + h * 0.72, cw, h * 0.4, 0.0, 0xFFD9E8, 0xE3D9FF);
            }
            1 => {
                grad_rrect(cr, x, y, cw, h, 0.0, 0xC9F2E4, 0xDDF3FF);
                fill_circle(cr, x + cw * 0.2, y + h * 0.28, h * 0.16, hx(0xFFFFFF, 0.85));
                grad_rrect(cr, x, y + h * 0.66, cw, h * 0.5, 0.0, 0x9FE3D0, 0x7CCFE8);
            }
            _ => {
                grad_rrect(cr, x, y, cw, h, 0.0, 0x4B3B66, 0x7E6BAF);
                for dy in [0.2f64, 0.34, 0.52, 0.62] {
                    fill_circle(cr, x + cw * (0.2 + dy * 0.9), y + h * dy, 1.8, hx(0xFFFFFF, 0.85));
                }
                fill_circle(cr, x + cw * 0.74, y + h * 0.26, h * 0.14, hx(0xFFE9B8, 0.95));
                grad_rrect(cr, x, y + h * 0.72, cw, h * 0.4, 0.0, 0x5B467E, 0x352847);
            }
        }
        restore(cr);
        // 名称 + 选中标记
        text_l(cr, names[i], x + 4.0, y + h + 20.0, "Noto Sans CJK SC Medium 13px", hx(INK, 0.95));
        if selected {
            fill_rrect(cr, x + cw - 66.0, y + h + 8.0, 62.0, 24.0, 12.0, hx(PINK, 1.0));
            text_c(cr, "使用中", x + cw - 35.0, y + h + 20.0, "Noto Sans CJK SC Medium 11px", hx(0xFFFFFF, 0.98));
        }
    }
    text_l(cr, "壁纸配置保存在 ~/.config/qianyu/wallpaper，桌面壳会实时感知并重绘。", CONTENT_X + 24.0, y0 + 292.0, "Noto Sans CJK SC 12px", hx(INK2, 0.9));
}

unsafe fn draw_input(cr: *mut c_void, y0: f64, cur: &str, hover: Option<usize>, content_w: f64) {
    let w = (content_w - 48.0 - 24.0).min(560.0);
    let opts = [("fcitx5", "fcitx5 拼音（默认）", "开源免费、轻量快速，支持中文拼音与常用符号"), ("ibus", "IBus（备选）", "GNOME / GTK 系开源输入法框架，可搭配 rime 使用")];
    for (i, (id, name, desc)) in opts.iter().enumerate() {
        let x = CONTENT_X + 24.0;
        let y = y0 + 186.0 + i as f64 * 96.0;
        let selected = cur == *id;
        fill_rrect(cr, x, y, w, 82.0, 16.0, if selected { hx(0xFFE9F2, 1.0) } else if hover == Some(i) { hx(0xFBF2F7, 1.0) } else { hx(0xFFFFFF, 0.95) });
        stroke_rrect(cr, x, y, w, 82.0, 16.0, if selected { hx(PINK, 1.0) } else { hx(PINK_LINE, 0.85) }, if selected { 2.0 } else { 1.0 });
        fill_circle(cr, x + 34.0, y + 41.0, 18.0, hx(if selected { PINK } else { 0xFFD6E6 }, 1.0));
        if selected {
            // 对勾
            line(cr, x + 26.0, y + 42.0, x + 32.0, y + 48.0, hx(0xFFFFFF, 1.0), 2.6);
            line(cr, x + 32.0, y + 48.0, x + 43.0, y + 34.0, hx(0xFFFFFF, 1.0), 2.6);
        }
        text_l(cr, name, x + 66.0, y + 28.0, "Noto Sans CJK SC Bold 13.5px", hx(INK, 0.98));
        text_l(cr, desc, x + 66.0, y + 54.0, "Noto Sans CJK SC 12px", hx(INK2, 0.95));
        if selected {
            fill_rrect(cr, x + w - 74.0, y + 12.0, 62.0, 22.0, 11.0, hx(PINK, 0.95));
            text_c(cr, "已选用", x + w - 43.0, y + 23.0, "Noto Sans CJK SC Medium 10.5px", hx(0xFFFFFF, 0.98));
        }
    }
}

fn lh_of(kind: u8) -> f64 {
    match kind {
        0 => 32.0,
        1 => 26.0,
        4 => 10.0,
        _ => 23.0,
    }
}

fn page_height(p: &Page) -> f64 {
    p.lines.iter().map(|l| lh_of(l.kind)).sum()
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, pages: &[Page], sel: usize, scroll: f64, hover_side: Option<usize>, hover_card: Option<usize>, cur_wp: usize, cur_im: &str, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 侧栏
    fill_rect(cr, 0.0, TITLEBAR_H as f64, SIDEBAR_W as f64, hf - TITLEBAR_H as f64, hx(SIDE_BG, 1.0));
    line(cr, SIDEBAR_W as f64, (TITLEBAR_H + 6) as f64, SIDEBAR_W as f64, hf - 10.0, hx(PINK_LINE, 0.8), 1.0);
    text_l(cr, "系统设置", 20.0, (TITLEBAR_H + 26) as f64, "Noto Sans CJK SC Bold 11px", hx(INK2, 0.95));
    let dots = [0xFF94BEu32, 0x4FBF9F, 0x8FD3F4, 0xC9B8FF, 0xFFD36E, 0x9C86F0];
    for i in 0..SIDES.len() {
        let y = TITLEBAR_H as f64 + 46.0 + i as f64 * 44.0;
        let active = i == sel;
        let hover = hover_side == Some(i);
        if active || hover {
            fill_rrect(cr, 10.0, y, (SIDEBAR_W - 20) as f64, 38.0, 19.0, if active { hx(0xFFD6E6, 1.0) } else { hx(0xFFE9F1, 1.0) });
        }
        fill_circle(cr, 28.0, y + 19.0, 5.0, hx(dots[i], 1.0));
        text_l(cr, SIDES[i], 42.0, y + 19.0, "Noto Sans CJK SC Medium 12.5px", hx(INK, if active { 1.0 } else { 0.9 }));
    }
    text_l(cr, "qianyu OS 1.0.0", 20.0, hf - 28.0, "Noto Sans CJK SC 10.5px", hx(INK2, 0.65));
    text_l(cr, "蒙阴乾羽网络科技有限公司", 20.0, hf - 14.0, "Noto Sans CJK SC 10.5px", hx(INK2, 0.6));

    // 内容卡片
    let cx = CONTENT_X;
    let cw = wf - cx - 16.0;
    let ch = hf - (TITLEBAR_H + 14) as f64 - 14.0;
    let cy = (TITLEBAR_H + 14) as f64;
    fill_rrect(cr, cx, cy, cw, ch, 16.0, hx(0xFFFFFF, 0.96));
    stroke_rrect(cr, cx, cy, cw, ch, 16.0, hx(PINK_LINE, 0.7), 1.0);

    let page = &pages[sel];
    let view_h = ch - 34.0;
    let max_scroll = (page_height(page) + 24.0 - view_h).max(0.0);
    let sc = scroll.clamp(0.0, max_scroll);
    save(cr);
    clip_rect(cr, cx + 1.0, cy + 1.0, cw - 2.0, ch - 2.0);
    let px = cx + 24.0;
    let mut y = cy + 20.0 - sc;
    for l in &page.lines {
        let (lh, font, col) = match l.kind {
            0 => (32.0, "Noto Sans CJK SC Bold 18px", hx(INK, 1.0)),
            1 => (26.0, "Noto Sans CJK SC Bold 14px", hx(0xB84A7A, 1.0)),
            3 => (24.0, "Noto Sans CJK SC Medium 13px", hx(INK, 0.94)),
            4 => (10.0, "Noto Sans CJK SC 13px", hx(INK, 0.0)),
            _ => (23.0, "Noto Sans CJK SC 13px", hx(INK, 0.86)),
        };
        if l.kind != 4 && y + lh > cy + 2.0 && y < cy + ch {
            text_at(cr, &l.text, px, y, font, col);
        }
        y += lh;
    }
    // 交互区域（仅第一屏显示）
    if sel == 0 {
        draw_wallpapers(cr, cy - 10.0, cur_wp, hover_card, cw);
    } else if sel == 1 {
        draw_input(cr, cy - 10.0, cur_im, hover_card, cw);
    }
    restore(cr);
    if max_scroll > 0.0 {
        let total = page_height(page).max(1.0);
        let f0 = sc / total;
        let f1 = (sc + view_h) / total;
        draw_scrollbar(cr, wf - 22.0, cy + 12.0, ch - 24.0, f0, f1.min(1.0), hx(0xFF7FAE, 0.55));
    }
    text_r(cr, "qianyu OS 1.0.0 · 系统设置", wf - 24.0, hf - 22.0, "Noto Sans CJK SC 10.5px", hx(INK2, 0.55));
}

fn in_side(x: f64, y: f64) -> Option<usize> {
    if x < SIDEBAR_W as f64 && y > (TITLEBAR_H + 42) as f64 {
        let i = ((y - (TITLEBAR_H + 46) as f64) / 44.0) as i32;
        if i >= 0 && (i as usize) < SIDES.len() {
            return Some(i as usize);
        }
    }
    None
}

fn in_card(sel: usize, x: f64, y: f64, content_w: f64) -> Option<usize> {
    if sel == 0 {
        let cw = ((content_w - 48.0 - 32.0) / 3.0).min(220.0);
        let y0 = (TITLEBAR_H + 14) as f64 - 10.0 + 96.0;
        for i in 0..3 {
            let cx = CONTENT_X + 24.0 + i as f64 * (cw + 16.0);
            if x >= cx - 6.0 && x <= cx + cw + 6.0 && y >= y0 - 6.0 && y <= y0 + 120.0 + 38.0 {
                return Some(i);
            }
        }
    } else if sel == 1 {
        let y0 = (TITLEBAR_H + 14) as f64 - 10.0 + 186.0;
        for i in 0..2 {
            let cy = y0 + i as f64 * 96.0;
            let iw = (content_w - 48.0 - 24.0).min(560.0);
            if x >= CONTENT_X + 24.0 && x <= CONTENT_X + 24.0 + iw && y >= cy && y <= cy + 82.0 {
                return Some(i);
            }
        }
    }
    None
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("qianyu-settings 1.0.0");
        return;
    }
    let mut win = match Window::create_app("系统设置 — qianyu OS", "qianyu-settings", 940, 660, false, "settings") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-settings] 启动失败: {}", e);
            std::process::exit(1);
        }
    };
    let pages: Vec<Page> = unsafe {
        let surf = cairo_image_surface_create(0, 8, 8);
        let cr = cairo_create(surf);
        let max_w = (win.width as f64) - CONTENT_X - 16.0 - 24.0 * 2.0;
        let p = build_pages(cr, max_w);
        cairo_destroy(cr);
        cairo_surface_destroy(surf);
        p
    };
    let mut sel = 0usize;
    let mut hover_side: Option<usize> = None;
    let mut hover_card: Option<usize> = None;
    let mut cur_wp = wallpaper_index();
    let mut cur_im = input_method();
    let mut dirty = true;
    let max_scroll_of = |s: usize, win_h: i32| -> f64 {
        let ch = (win_h as f64) - (TITLEBAR_H + 14) as f64 - 14.0;
        (page_height(&pages[s]) + 24.0 - (ch - 34.0)).max(0.0)
    };
    let mut scroll = 0.0f64;
    loop {
        if win.closed {
            break;
        }
        // 壁纸可能被桌面壳或其他方式修改，定期同步
        let wpi = wallpaper_index();
        if wpi != cur_wp {
            cur_wp = wpi;
            dirty = true;
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw(cr, w, h, &pages, sel, scroll, hover_side, hover_card, cur_wp, &cur_im, &ts) }) {
                dirty = false;
            }
        }
        let evs = win.pump(if dirty { 8 } else { 40 });
        for ev in evs {
            match ev {
                Input::Close => win.close(),
                Input::Redraw => dirty = true,
                Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let hs = in_side(x, y);
                    if hs != hover_side {
                        hover_side = hs;
                        dirty = true;
                    }
                    let cw_now = (win.width as f64) - CONTENT_X - 16.0;
                    let hc = if y > TITLEBAR_H as f64 { in_card(sel, x, y, cw_now) } else { None };
                    if hc != hover_card {
                        hover_card = hc;
                        dirty = true;
                    }
                }
                Input::PointerLeave => {
                    hover_side = None;
                    hover_card = None;
                    dirty = true;
                }
                Input::Axis { v } => {
                    let m = max_scroll_of(sel, win.height);
                    if v > 0.0 {
                        scroll = (scroll - 64.0).max(0.0);
                    } else if v < 0.0 {
                        scroll = (scroll + 64.0).min(m);
                    }
                    dirty = true;
                }
                Input::Key(k) => {
                    let m = max_scroll_of(sel, win.height);
                    match k.keysym {
                        0xff52 => scroll = (scroll - 56.0).max(0.0),
                        0xff54 => scroll = (scroll + 56.0).min(m),
                        0xff55 => scroll = (scroll - 360.0).max(0.0),
                        0xff56 => scroll = (scroll + 360.0).min(m),
                        0xff50 => scroll = 0.0,
                        0xff57 => scroll = m,
                        _ => continue,
                    }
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
                    if let Some(i) = in_side(x, y) {
                        sel = i;
                        scroll = 0.0;
                        hover_card = None;
                        dirty = true;
                        continue;
                    }
                    if scroll <= 1.0 {
                        let cw_now = (win.width as f64) - CONTENT_X - 16.0;
                        if let Some(c) = in_card(sel, x, y, cw_now) {
                        if sel == 0 {
                            cur_wp = c;
                            set_wallpaper(c);
                        } else if sel == 1 {
                            cur_im = if c == 0 { "fcitx5".to_string() } else { "ibus".to_string() };
                            set_input_method(&cur_im);
                        }
                        dirty = true;
                    }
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