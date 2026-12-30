// qianyu-notice — qianyu OS 1.0.0 轻量中文提示窗口
// 用法：qianyu-notice "标题" "正文内容" [图标类型 browser|files|settings|help|terminal]
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;

const BG: u32 = PAPER;

struct Msg {
    title: String,
    lines: Vec<String>,
    icon: String,
}

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, m: &Msg, hover_ok: bool, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 图标圆底
    let ix = 56.0f64;
    let iy = 46.0 + (hf - 46.0) * 0.34;
    fill_circle(cr, ix, iy, 26.0, hx(PINK_SOFT, 1.0));
    draw_app_icon(cr, ix - 13.0, iy - 13.0, 26.0, &m.icon);

    // 标题
    text_l(cr, &m.title, 98.0, iy - 10.0, "Noto Sans CJK SC Bold 16px", hx(INK, 1.0));

    // 正文
    let mut y = iy + 30.0;
    for l in &m.lines {
        text_l(cr, l, 34.0, y, "Noto Sans CJK SC 13px", hx(INK, 0.86));
        y += 24.0;
    }

    // 按钮
    let bw = 108.0;
    let bh = 38.0;
    let bx = wf - bw - 26.0;
    let by = hf - bh - 20.0;
    fill_rrect(cr, bx, by, bw, bh, 19.0, if hover_ok { hx(PINK, 1.0) } else { hx(0xFF7FAE, 1.0) });
    text_c(cr, "好的", bx + bw / 2.0, by + bh / 2.0, "Noto Sans CJK SC Bold 13px", hx(0xFFFFFF, 1.0));
}

fn max_line_y(lines: &[String]) -> f64 {
    108.0 + lines.len() as f64 * 24.0
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("qianyu-notice 1.0.0");
        return;
    }
    let title = args.get(1).cloned().unwrap_or_else(|| "提示".to_string());
    let body = args.get(2).cloned().unwrap_or_default();
    let icon = args.get(3).cloned().unwrap_or_else(|| "help".to_string());
    let mut raw: Vec<String> = Vec::new();
    for para in body.split('\n') {
        for seg in para.split("\\n") {
            raw.push(seg.to_string());
        }
    }
    let win_w = 620i32;
    let wrapped: Vec<String> = unsafe {
        let surf = cairo_image_surface_create(0, 8, 8);
        let cr = cairo_create(surf);
        let mut v: Vec<String> = Vec::new();
        for r in &raw {
            if r.is_empty() {
                continue;
            }
            for l in wrap_lines(cr, r, "Noto Sans CJK SC 13px", (win_w - 68) as f64) {
                v.push(l);
            }
        }
        cairo_destroy(cr);
        cairo_surface_destroy(surf);
        v
    };
    let win_h = (max_line_y(&wrapped) + 128.0).max(240.0) as i32;
    let m = Msg { title, lines: wrapped, icon };

    let mut win = match Window::create_app("提示 — qianyu OS", "qianyu-notice", win_w, win_h, true, "help") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-notice] 启动失败: {}", e);
            std::process::exit(1);
        }
    };
    let mut hover_ok = false;
    let mut dirty = true;
    loop {
        if win.closed {
            break;
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw(cr, w, h, &m, hover_ok, &ts) }) {
                dirty = false;
            }
        }
        for ev in win.pump(if dirty { 8 } else { 40 }) {
            match ev {
                Input::Close => win.close(),
                Input::Redraw | Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let wf = win.width as f64;
                    let hf = win.height as f64;
                    let hov = x >= wf - 134.0 && y >= hf - 58.0;
                    if hov != hover_ok {
                        hover_ok = hov;
                        dirty = true;
                    }
                }
                Input::PointerButton { button, pressed, .. } => {
                    if pressed && button == 0x110 {
                        win.close();
                    }
                }
                Input::Key(_) | Input::Text(_) => win.close(),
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
