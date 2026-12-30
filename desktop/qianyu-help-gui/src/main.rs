// qianyu-help-gui — qianyu OS 1.0.0 系统使用手册（图形版）
// 读取 /usr/share/qianyu/docs/*.md（UTF-8，Agent 也可直接读取同一份文档），全中文渲染。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::path::Path;

const DOC_DIR: &str = "/usr/share/qianyu/docs";
const SIDEBAR_W: i32 = 208;
const BG: u32 = PAPER;
const SIDE_BG: u32 = 0xFFF0F7;

struct WLine {
    kind: u8, // 0 一级标题 1 二级标题 2 正文 3 列表项 4 空行
    text: String,
}

struct Doc {
    title: String,
    lines: Vec<WLine>,
}

fn wrap_kind(cr: *mut c_void, kind: u8, text: &str, max_w: f64) -> Vec<WLine> {
    let font = match kind {
        0 => "Noto Sans CJK SC Bold 19px",
        1 => "Noto Sans CJK SC Bold 15px",
        _ => "Noto Sans CJK SC 13.5px",
    };
    unsafe {
        if text.is_empty() {
            return vec![WLine { kind: 4, text: String::new() }];
        }
        wrap_lines(cr, text, font, max_w)
            .into_iter()
            .map(|t| WLine { kind, text: t })
            .collect()
    }
}

fn clean_inline(s: &str) -> String {
    s.replace("**", "").replace("__", "").replace("`", "")
}

fn parse_doc(cr: *mut c_void, title: &str, src: &str, max_w: f64) -> Doc {
    let mut lines = Vec::new();
    for raw in src.lines() {
        let l = raw.trim_end();
        let t = l.trim_start();
        if t.is_empty() {
            if !lines.is_empty() {
                lines.push(WLine { kind: 4, text: String::new() });
            }
            continue;
        }
        if let Some(h) = t.strip_prefix("### ") {
            lines.extend(wrap_kind(cr, 1, &clean_inline(h), max_w));
        } else if let Some(h) = t.strip_prefix("## ") {
            lines.extend(wrap_kind(cr, 1, &clean_inline(h), max_w));
        } else if let Some(h) = t.strip_prefix("# ") {
            lines.extend(wrap_kind(cr, 0, &clean_inline(h), max_w));
        } else if let Some(b) = t.strip_prefix("- ").or_else(|| t.strip_prefix("* ")) {
            lines.extend(wrap_kind(cr, 3, &format!("· {}", clean_inline(b)), max_w - 16.0));
        } else if t.starts_with("```") {
            continue;
        } else {
            lines.extend(wrap_kind(cr, 2, &clean_inline(t), max_w));
        }
    }
    // 去掉连续空行
    let mut out: Vec<WLine> = Vec::new();
    for w in lines {
        if w.kind == 4 && out.last().map(|x| x.kind == 4).unwrap_or(true) {
            continue;
        }
        out.push(w);
    }
    Doc { title: title.to_string(), lines: out }
}

fn load_docs(cr: *mut c_void, max_w: f64) -> Vec<Doc> {
    let mut docs: Vec<Doc> = Vec::new();
    let mut files: Vec<_> = fs::read_dir(DOC_DIR)
        .map(|rd| rd.flatten().map(|e| e.path()).filter(|p| p.extension().and_then(|e| e.to_str()) == Some("md")).collect())
        .unwrap_or_default();
    files.sort();
    for p in files {
        if let Ok(content) = fs::read_to_string(&p) {
            let fname = p.file_name().unwrap_or_default().to_string_lossy().to_string();
            let pretty = fname.trim_end_matches(".md").to_string();
            docs.push(parse_doc(cr, &pretty, &content, max_w));
        }
    }
    if docs.is_empty() {
        let fallback = "# 欢迎使用 qianyu OS 1.0.0\n\n系统手册目录 /usr/share/qianyu/docs 暂无文档。\n请查看 /usr/share/qianyu/docs 或运行 qianyu-help 获取帮助。";
        docs.push(parse_doc(cr, "使用手册", fallback, max_w));
    }
    docs
}

fn about_doc(cr: *mut c_void, max_w: f64) -> Doc {
    let text = "关于 qianyu\n\n\
qianyu OS 1.0.0 是由 蒙阴乾羽网络科技有限公司 出品的自研 Linux 桌面操作系统（从零构建的 Linux From Scratch 12.2 + systemd 路线，Linux 内核 6.8.12-qianyu）。\n\n\
公司信息\n\n\
· 公司名称：蒙阴乾羽网络科技有限公司\n\
· 联系邮箱：qy@qycn.cc\n\
· 官方网站：qy69.cn（https://qy69.cn）\n\n\
系统特性\n\n\
· 全中文界面：桌面、开始菜单、窗口标题栏、右键菜单、设置与手册全部中文\n\
· 现代可爱简约设计：浅色奶白 + 莓粉点亮，三套壁纸可切换\n\
· 自研 Rust 桌面壳与应用：qianyu-desktop 桌面壳、qianyu-terminal 终端、qianyu-files 文件管理器、qianyu-settings 设置、qianyu-help-gui 使用手册\n\
· 保留 Linux 命令行与全部传统工具\n\
· 免密码、免登录：不强制开机/日常操作输入密码，把选择权留给用户\n\
· 隐私友好：不向任何第三方服务器发送数据\n\
· 模块化设计：/etc/qianyu/modules 下按功能划分模块，便于维护与扩展\n\
· 支持环境变量：/etc/qianyu/env.d/*.sh 与 ~/.qianyu/env.sh\n\
· 可被 Agent 读取：系统介绍与教程位于 /usr/share/qianyu/docs，供本机 Agent 读取\n\n\
开源软件\n\n\
本系统在「设置 → 开源软件」中列出了所使用的全部开源软件与许可协议。";
    parse_doc(cr, "关于公司与系统", text, max_w)
}

fn line_h(kind: u8) -> f64 {
    match kind {
        0 => 36.0,
        1 => 28.0,
        4 => 12.0,
        _ => 23.0,
    }
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, docs: &[Doc], sel: usize, scroll: f64, hover_side: Option<usize>, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 侧栏
    fill_rect(cr, 0.0, TITLEBAR_H as f64, SIDEBAR_W as f64, hf - TITLEBAR_H as f64, hx(SIDE_BG, 1.0));
    line(cr, SIDEBAR_W as f64, (TITLEBAR_H + 6) as f64, SIDEBAR_W as f64, hf - 10.0, hx(PINK_LINE, 0.8), 1.0);
    text_l(cr, "手册目录", 20.0, (TITLEBAR_H + 26) as f64, "Noto Sans CJK SC Bold 11px", hx(INK2, 0.95));
    for (i, d) in docs.iter().enumerate() {
        let y = TITLEBAR_H as f64 + 48.0 + i as f64 * 44.0;
        let active = i == sel;
        let hover = hover_side == Some(i);
        if active || hover {
            fill_rrect(cr, 10.0, y, (SIDEBAR_W - 20) as f64, 38.0, 19.0, if active { hx(0xD8F3EA, 1.0) } else { hx(0xEAF9F3, 1.0) });
        }
        fill_circle(cr, 28.0, y + 19.0, 5.0, hx(if active { 0x4FBF9F } else { 0x9FE3D0 }, 1.0));
        save(cr);
        clip_rect(cr, 42.0, y, (SIDEBAR_W - 52) as f64, 38.0);
        text_l(cr, &d.title, 42.0, y + 19.0, "Noto Sans CJK SC Medium 12px", hx(INK, if active { 1.0 } else { 0.9 }));
        restore(cr);
    }
    text_l(cr, "提示：详见 /usr/share/qianyu/docs", 20.0, hf - 26.0, "Noto Sans CJK SC 10.5px", hx(INK2, 0.7));

    // 内容卡片
    let cx = (SIDEBAR_W + 16) as f64;
    let cw = wf - cx - 16.0;
    let ch = hf - (TITLEBAR_H + 14) as f64 - 14.0;
    let cy = (TITLEBAR_H + 14) as f64;
    fill_rrect(cr, cx, cy, cw, ch, 16.0, hx(0xFFFFFF, 0.95));
    stroke_rrect(cr, cx, cy, cw, ch, 16.0, hx(PINK_LINE, 0.7), 1.0);

    let doc = &docs[sel.min(docs.len() - 1)];
    let pad_x = 26.0;
    let text_w = cw - pad_x * 2.0;
    // 计算总高度
    let mut total = 0.0f64;
    for l in &doc.lines {
        total += line_h(l.kind);
    }
    let view_h = ch - 24.0;
    let max_scroll = (total - view_h).max(0.0);
    let sc = scroll.clamp(0.0, max_scroll);

    save(cr);
    clip_rect(cr, cx + 1.0, cy + 10.0, cw - 2.0, ch - 20.0);
    let mut y = cy + 14.0 - sc;
    for l in &doc.lines {
        let lh = line_h(l.kind);
        if y + lh >= cy + 6.0 && y <= cy + ch - 6.0 {
            let (font, col) = match l.kind {
                0 => ("Noto Sans CJK SC Bold 19px", hx(INK, 1.0)),
                1 => ("Noto Sans CJK SC Bold 15px", hx(0xB84A7A, 1.0)),
                3 => ("Noto Sans CJK SC 13.5px", hx(INK, 0.92)),
                4 => ("Noto Sans CJK SC 13.5px", hx(INK, 0.0)),
                _ => ("Noto Sans CJK SC 13.5px", hx(INK, 0.88)),
            };
            if l.kind != 4 {
                let tx = if l.kind == 3 { cx + pad_x + 8.0 } else { cx + pad_x };
                text_at(cr, &l.text, tx, y + 3.0, font, col);
            }
            if l.kind == 1 {
                line(cr, cx + pad_x, y + lh - 5.0, cx + pad_x + (text_w * 0.22).min(120.0), y + lh - 5.0, hx(0xFFB7D2, 0.9), 2.0);
            }
        }
        y += lh;
        if y > cy + ch + 40.0 && sc + lh < total {
            // 继续累计总高由上方 total 计算，这里只绘制可视部分
        }
    }
    restore(cr);

    // 滚动条
    if max_scroll > 0.0 {
        let f0 = sc / total;
        let f1 = (sc + view_h) / total;
        draw_scrollbar(cr, wf - 22.0, cy + 14.0, ch - 28.0, f0, f1, hx(0x4FBF9F, 0.55));
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("qianyu-help-gui 1.0.0");
        return;
    }
    let mut win = match Window::create_app("使用手册 — qianyu OS", "qianyu-help-gui", 960, 660, false, "help") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-help-gui] 启动失败: {}", e);
            std::process::exit(1);
        }
    };
    // 先测量 & 解析文档（用临时 cairo 表面量文字宽度，不依赖窗口缓冲）
    let docs: Vec<Doc> = unsafe {
        let surf = cairo_tmp_surface();
        let cr = cairo_tmp_cr(surf);
        let max_w = (win.width as f64) - (SIDEBAR_W + 16) as f64 - 16.0 - 26.0 * 2.0;
        let mut d = load_docs(cr, max_w);
        d.push(about_doc(cr, max_w));
        cairo_tmp_done(cr, surf);
        d
    };
    let mut sel = 0usize;
    let mut scroll = 0.0f64;
    let mut hover_side: Option<usize> = None;
    let mut dirty = true;
    // 预计算每页总高（用于滚动钳制）
    let page_total = |i: usize, win_h: i32| -> f64 {
        let ch = (win_h as f64) - (TITLEBAR_H + 14) as f64 - 14.0;
        let t: f64 = docs[i].lines.iter().map(|l| line_h(l.kind)).sum();
        (t - (ch - 24.0)).max(0.0)
    };
    loop {
        if win.closed {
            break;
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw(cr, w, h, &docs, sel, scroll, hover_side, &ts) }) {
                dirty = false;
            }
        }
        let evs = win.pump(if dirty { 8 } else { 30 });
        for ev in evs {
            match ev {
                Input::Close => win.close(),
                Input::Redraw => dirty = true,
                Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let hs = if x < SIDEBAR_W as f64 && y > (TITLEBAR_H + 44) as f64 {
                        let i = ((y - (TITLEBAR_H + 48) as f64) / 44.0) as i32;
                        if i >= 0 && (i as usize) < docs.len() { Some(i as usize) } else { None }
                    } else {
                        None
                    };
                    if hs != hover_side {
                        hover_side = hs;
                        dirty = true;
                    }
                }
                Input::PointerLeave => {
                    hover_side = None;
                    dirty = true;
                }
                Input::Axis { v } => {
                    let maxs = page_total(sel, win.height);
                    if v > 0.0 {
                        scroll = (scroll - 70.0).max(0.0);
                    } else if v < 0.0 {
                        scroll = (scroll + 70.0).min(maxs);
                    }
                    dirty = true;
                }
                Input::PointerButton { button, pressed, .. } => {
                    if pressed && button == 0x110 {
                        let (x, y) = (win.pointer_x, win.pointer_y);
                        if x < SIDEBAR_W as f64 && y > (TITLEBAR_H + 44) as f64 {
                            let i = ((y - (TITLEBAR_H + 48) as f64) / 44.0) as i32;
                            if i >= 0 && (i as usize) < docs.len() {
                                sel = i as usize;
                                scroll = 0.0;
                                dirty = true;
                            }
                        }
                    }
                }
                Input::Key(k) => {
                    const KS_UP: u32 = 0xff52;
                    const KS_DOWN: u32 = 0xff54;
                    const KS_PGUP: u32 = 0xff55;
                    const KS_PGDN: u32 = 0xff56;
                    const KS_HOME: u32 = 0xff50;
                    const KS_END: u32 = 0xff57;
                    let maxs = page_total(sel, win.height);
                    match k.keysym {
                        KS_UP => scroll = (scroll - 60.0).max(0.0),
                        KS_DOWN => scroll = (scroll + 60.0).min(maxs),
                        KS_PGUP => scroll = (scroll - 420.0).max(0.0),
                        KS_PGDN => scroll = (scroll + 420.0).min(maxs),
                        KS_HOME => scroll = 0.0,
                        KS_END => scroll = maxs,
                        _ => continue,
                    }
                    dirty = true;
                }
                _ => {}
            }
        }
    }
}

// 临时 cairo 表面小工具（用于启动时量文字宽度）
extern "C" {
    fn cairo_image_surface_create(format: i32, w: i32, h: i32) -> *mut c_void;
    fn cairo_create(surf: *mut c_void) -> *mut c_void;
    fn cairo_destroy(cr: *mut c_void);
    fn cairo_surface_destroy(surf: *mut c_void);
}
unsafe fn cairo_tmp_surface() -> *mut c_void {
    cairo_image_surface_create(0, 8, 8)
}
unsafe fn cairo_tmp_cr(s: *mut c_void) -> *mut c_void {
    cairo_create(s)
}
unsafe fn cairo_tmp_done(cr: *mut c_void, s: *mut c_void) {
    cairo_destroy(cr);
    cairo_surface_destroy(s);
}
#[allow(dead_code)]
fn _unused(p: &Path) -> bool {
    p.exists()
}