// qianyu-desktop — qianyu OS 1.0.0 桌面壳
// 纯 Rust、零第三方 crate：直接手写 Wayland 线协议（wl_shm + wlr-layer-shell），
// 通过 FFI 调用系统自带的 cairo / pango 完成矢量绘制与中文排版。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use std::collections::HashMap;
use std::ffi::{c_char, c_int, c_void, CString};
use std::fs;
use std::io::{Read, Write};
use std::os::unix::io::{AsRawFd, RawFd};
use std::os::unix::net::UnixStream;
use std::path::PathBuf;
use std::process::Command;
use std::ptr::{null, null_mut};
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};

const VERSION: &str = "1.0.0";
static FIRST_FRAME_SENT: AtomicBool = AtomicBool::new(false);
static FIRST_FRAME_CB: AtomicU32 = AtomicU32::new(0);
const FRAC_PI_2: f64 = std::f64::consts::FRAC_PI_2;
const PI: f64 = std::f64::consts::PI;
const TAU: f64 = std::f64::consts::TAU;

// ───────────────────────────── FFI ─────────────────────────────

#[repr(C)]
struct IoVec {
    iov_base: *mut c_void,
    iov_len: usize,
}
#[repr(C)]
struct MsgHdr {
    msg_name: *mut c_void,
    msg_namelen: u32,
    msg_iov: *mut IoVec,
    msg_iovlen: usize,
    msg_control: *mut c_void,
    msg_controllen: usize,
    msg_flags: i32,
}
#[repr(C)]
struct CmsgHdr {
    cmsg_len: usize,
    cmsg_level: i32,
    cmsg_type: i32,
}
#[repr(C)]
struct PollFd {
    fd: c_int,
    events: i16,
    revents: i16,
}
#[repr(C)]
struct Tm {
    tm_sec: i32,
    tm_min: i32,
    tm_hour: i32,
    tm_mday: i32,
    tm_mon: i32,
    tm_year: i32,
    tm_wday: i32,
    tm_yday: i32,
    tm_isdst: i32,
    tm_gmtoff: i64,
    tm_zone: *const c_char,
}

extern "C" {
    fn memfd_create(name: *const c_char, flags: u32) -> c_int;
    fn ftruncate(fd: c_int, len: i64) -> c_int;
    fn mmap(addr: *mut c_void, len: usize, prot: c_int, flags: c_int, fd: c_int, off: i64) -> *mut c_void;
    fn munmap(addr: *mut c_void, len: usize) -> c_int;
    fn close(fd: c_int) -> c_int;
    fn sendmsg(fd: c_int, msg: *const MsgHdr, flags: c_int) -> isize;
    fn poll(fds: *mut PollFd, nfds: u64, timeout: c_int) -> c_int;
    fn time(t: *mut i64) -> i64;
    fn localtime_r(t: *const i64, tm: *mut Tm) -> *mut Tm;

    fn cairo_image_surface_create(format: c_int, w: c_int, h: c_int) -> *mut c_void;
    fn cairo_image_surface_create_for_data(data: *mut u8, format: c_int, w: c_int, h: c_int, stride: c_int) -> *mut c_void;
    fn cairo_surface_flush(s: *mut c_void);
    fn cairo_surface_write_to_png(s: *mut c_void, filename: *const c_char) -> c_int;
    fn cairo_surface_destroy(s: *mut c_void);
    fn cairo_create(s: *mut c_void) -> *mut c_void;
    fn cairo_destroy(cr: *mut c_void);
    fn cairo_set_source_rgba(cr: *mut c_void, r: f64, g: f64, b: f64, a: f64);
    fn cairo_set_line_width(cr: *mut c_void, w: f64);
    fn cairo_set_line_cap(cr: *mut c_void, c: c_int);
    fn cairo_set_line_join(cr: *mut c_void, j: c_int);
    fn cairo_new_path(cr: *mut c_void);
    fn cairo_new_sub_path(cr: *mut c_void);
    fn cairo_close_path(cr: *mut c_void);
    fn cairo_arc(cr: *mut c_void, x: f64, y: f64, r: f64, a1: f64, a2: f64);
    fn cairo_move_to(cr: *mut c_void, x: f64, y: f64);
    fn cairo_line_to(cr: *mut c_void, x: f64, y: f64);
    fn cairo_curve_to(cr: *mut c_void, x1: f64, y1: f64, x2: f64, y2: f64, x3: f64, y3: f64);
    fn cairo_rectangle(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64);
    fn cairo_fill(cr: *mut c_void);
    fn cairo_fill_preserve(cr: *mut c_void);
    fn cairo_stroke(cr: *mut c_void);
    fn cairo_paint(cr: *mut c_void);
    fn cairo_paint_with_alpha(cr: *mut c_void, a: f64);
    fn cairo_save(cr: *mut c_void);
    fn cairo_restore(cr: *mut c_void);
    fn cairo_translate(cr: *mut c_void, x: f64, y: f64);
    fn cairo_scale(cr: *mut c_void, sx: f64, sy: f64);
    fn cairo_rotate(cr: *mut c_void, a: f64);
    fn cairo_set_operator(cr: *mut c_void, op: c_int);
    fn cairo_pattern_create_linear(x0: f64, y0: f64, x1: f64, y1: f64) -> *mut c_void;
    fn cairo_pattern_add_color_stop_rgba(pat: *mut c_void, offset: f64, r: f64, g: f64, b: f64, a: f64);
    fn cairo_set_source(cr: *mut c_void, pat: *mut c_void);
    fn cairo_pattern_destroy(pat: *mut c_void);
    fn cairo_clip(cr: *mut c_void);
    fn cairo_reset_clip(cr: *mut c_void);

    fn pango_cairo_create_layout(cr: *mut c_void) -> *mut c_void;
    fn pango_cairo_show_layout(cr: *mut c_void, layout: *mut c_void);
    fn pango_font_description_from_string(s: *const c_char) -> *mut c_void;
    fn pango_font_description_free(d: *mut c_void);
    fn pango_layout_set_font_description(layout: *mut c_void, d: *mut c_void);
    fn pango_layout_set_text(layout: *mut c_void, s: *const c_char, len: c_int);
    fn pango_layout_get_pixel_size(layout: *mut c_void, w: *mut c_int, h: *mut c_int);
    fn g_object_unref(obj: *mut c_void);
}

// ───────────────────────────── 颜色 ─────────────────────────────

#[derive(Clone, Copy)]
struct Col(f64, f64, f64, f64);

fn hx(v: u32, a: f64) -> Col {
    Col(
        ((v >> 16) & 255) as f64 / 255.0,
        ((v >> 8) & 255) as f64 / 255.0,
        (v & 255) as f64 / 255.0,
        a,
    )
}

const INK: u32 = 0x4B3340; // 深葡萄灰（主文字）
const INK2: u32 = 0x8D7783; // 次级文字
const PINK: u32 = 0xFF94BE;
const PINK_SOFT: u32 = 0xFFE3EE;
const PINK_LINE: u32 = 0xF3D3E0;

// ───────────────────────────── 绘制基础 ─────────────────────────────

unsafe fn set_col(cr: *mut c_void, c: Col) {
    cairo_set_source_rgba(cr, c.0, c.1, c.2, c.3);
}

unsafe fn rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64) {
    let r = r.min(w / 2.0).min(h / 2.0).max(0.0);
    cairo_new_sub_path(cr);
    cairo_arc(cr, x + w - r, y + r, r, -FRAC_PI_2, 0.0);
    cairo_arc(cr, x + w - r, y + h - r, r, 0.0, FRAC_PI_2);
    cairo_arc(cr, x + r, y + h - r, r, FRAC_PI_2, PI);
    cairo_arc(cr, x + r, y + r, r, PI, 3.0 * FRAC_PI_2);
    cairo_close_path(cr);
}

unsafe fn fill_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c: Col) {
    rrect(cr, x, y, w, h, r);
    set_col(cr, c);
    cairo_fill(cr);
}

unsafe fn stroke_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c: Col, lw: f64) {
    rrect(cr, x, y, w, h, r);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_stroke(cr);
}

unsafe fn grad_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c1: u32, c2: u32) {
    let pat = cairo_pattern_create_linear(x, y, x + w, y + h);
    let a = hx(c1, 1.0);
    let b = hx(c2, 1.0);
    cairo_pattern_add_color_stop_rgba(pat, 0.0, a.0, a.1, a.2, 1.0);
    cairo_pattern_add_color_stop_rgba(pat, 1.0, b.0, b.1, b.2, 1.0);
    rrect(cr, x, y, w, h, r);
    cairo_set_source(cr, pat);
    cairo_fill(cr);
    cairo_pattern_destroy(pat);
}

unsafe fn fill_circle(cr: *mut c_void, cx: f64, cy: f64, r: f64, c: Col) {
    cairo_new_path(cr);
    cairo_arc(cr, cx, cy, r, 0.0, TAU);
    set_col(cr, c);
    cairo_fill(cr);
}

unsafe fn stroke_circle(cr: *mut c_void, cx: f64, cy: f64, r: f64, c: Col, lw: f64) {
    cairo_new_path(cr);
    cairo_arc(cr, cx, cy, r, 0.0, TAU);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_stroke(cr);
}

unsafe fn line(cr: *mut c_void, x1: f64, y1: f64, x2: f64, y2: f64, c: Col, lw: f64) {
    cairo_new_path(cr);
    cairo_move_to(cr, x1, y1);
    cairo_line_to(cr, x2, y2);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_set_line_cap(cr, 1);
    cairo_stroke(cr);
}

// ───────────── 文字（pango + cairo，支持中文 / emoji） ─────────────

unsafe fn text_size(cr: *mut c_void, s: &str, font: &str) -> (i32, i32) {
    let layout = pango_cairo_create_layout(cr);
    let f = CString::new(font).unwrap();
    let d = pango_font_description_from_string(f.as_ptr());
    pango_layout_set_font_description(layout, d);
    let t = CString::new(s).unwrap();
    pango_layout_set_text(layout, t.as_ptr(), -1);
    let mut w: c_int = 0;
    let mut h: c_int = 0;
    pango_layout_get_pixel_size(layout, &mut w, &mut h);
    pango_font_description_free(d);
    g_object_unref(layout);
    (w, h)
}

unsafe fn text_at(cr: *mut c_void, s: &str, x: f64, y: f64, font: &str, c: Col) {
    let layout = pango_cairo_create_layout(cr);
    let f = CString::new(font).unwrap();
    let d = pango_font_description_from_string(f.as_ptr());
    pango_layout_set_font_description(layout, d);
    let t = CString::new(s).unwrap();
    pango_layout_set_text(layout, t.as_ptr(), -1);
    cairo_move_to(cr, x, y);
    set_col(cr, c);
    pango_cairo_show_layout(cr, layout);
    pango_font_description_free(d);
    g_object_unref(layout);
}

/// 左对齐，垂直居中于 cy
unsafe fn text_l(cr: *mut c_void, s: &str, x: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, x, cy - h as f64 / 2.0, font, c);
    w as f64
}

/// 水平居中于 cx，垂直居中于 cy
unsafe fn text_c(cr: *mut c_void, s: &str, cx: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, cx - w as f64 / 2.0, cy - h as f64 / 2.0, font, c);
    w as f64
}

/// 右对齐于 right，垂直居中于 cy
unsafe fn text_r(cr: *mut c_void, s: &str, right: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, right - w as f64, cy - h as f64 / 2.0, font, c);
    w as f64
}

const F_BOLD: &str = "Noto Sans CJK SC Bold 14px";
const F_BOLD_S: &str = "Noto Sans CJK SC Bold 13px";
const F_MED: &str = "Noto Sans CJK SC Medium 13px";
const F_MED_S: &str = "Noto Sans CJK SC Medium 12px";
const F_REG: &str = "Noto Sans CJK SC 12px";
const F_DESC: &str = "Noto Sans CJK SC 10.5px";

// ───────────────────────────── 图标字形 ─────────────────────────────
// 全部在 64×64 的方框内以 (x, y) 为左上角矢量绘制，白色系为主。

unsafe fn draw_glyph(cr: *mut c_void, kind: &str, x: f64, y: f64) {
    let white = hx(0xFFFFFF, 0.96);
    cairo_set_line_cap(cr, 1);
    cairo_set_line_join(cr, 1);
    match kind {
        "trash" => {
            // 提手
            rrect(cr, x + 26.0, y + 9.0, 12.0, 8.0, 3.5);
            set_col(cr, white);
            cairo_set_line_width(cr, 2.6);
            cairo_stroke(cr);
            // 盖子
            fill_rrect(cr, x + 13.0, y + 15.0, 38.0, 7.0, 3.5, white);
            // 桶身
            fill_rrect(cr, x + 17.0, y + 26.0, 30.0, 29.0, 7.0, white);
            // 竖纹
            for dx in [25.0, 32.0, 39.0] {
                line(cr, x + dx, y + 33.0, x + dx, y + 48.0, hx(0x8FB6E6, 0.95), 2.4);
            }
        }
        "browser" => {
            // 地球：白底 + 粉色经纬线
            fill_circle(cr, x + 32.0, y + 32.0, 19.0, white);
            let pk = hx(0xE0689A, 0.95);
            stroke_circle(cr, x + 32.0, y + 32.0, 19.0, pk, 2.4);
            // 竖向经线椭圆
            cairo_save(cr);
            cairo_translate(cr, x + 32.0, y + 32.0);
            cairo_scale(cr, 0.46, 1.0);
            cairo_new_path(cr);
            cairo_arc(cr, 0.0, 0.0, 18.2, 0.0, TAU);
            set_col(cr, pk);
            cairo_set_line_width(cr, 2.2 / 0.46);
            cairo_stroke(cr);
            cairo_restore(cr);
            stress_hlines(cr, x + 32.0, y + 32.0, pk);
            // 小星星
            fill_circle(cr, x + 46.0, y + 15.0, 4.5, hx(0xFFE27A, 0.98));
        }
        "files" => {
            let amber = hx(0xE79A2B, 0.95);
            // 后页（标签）
            fill_rrect(cr, x + 10.0, y + 16.0, 24.0, 14.0, 5.0, hx(0xFFFFFF, 0.82));
            // 文件夹主体
            fill_rrect(cr, x + 9.0, y + 22.0, 46.0, 31.0, 7.0, white);
            stroke_rrect(cr, x + 9.0, y + 22.0, 46.0, 31.0, 7.0, amber, 2.0);
            // 爱心
            heart(cr, x + 32.0, y + 40.0, 6.5, amber);
        }
        "terminal" => {
            cairo_new_path(cr);
            cairo_move_to(cr, x + 17.0, y + 20.0);
            cairo_line_to(cr, x + 28.0, y + 31.0);
            cairo_line_to(cr, x + 17.0, y + 42.0);
            set_col(cr, white);
            cairo_set_line_width(cr, 3.6);
            cairo_stroke(cr);
            line(cr, x + 31.0, y + 43.0, x + 46.0, y + 43.0, white, 3.6);
        }
        "gear" => {
            let hole = hx(0x9C86F0, 1.0);
            for i in 0..8 {
                let a = i as f64 * TAU / 8.0;
                cairo_save(cr);
                cairo_translate(cr, x + 32.0, y + 32.0);
                cairo_rotate(cr, a);
                rrect(cr, -4.0, -22.0, 8.0, 12.0, 3.0);
                set_col(cr, white);
                cairo_fill(cr);
                cairo_restore(cr);
            }
            fill_circle(cr, x + 32.0, y + 32.0, 15.0, white);
            fill_circle(cr, x + 32.0, y + 32.0, 6.5, hole);
        }
        "book" => {
            let spine = hx(0x3FB79A, 0.95);
            fill_rrect(cr, x + 13.0, y + 11.0, 38.0, 42.0, 6.0, white);
            line(cr, x + 21.0, y + 13.0, x + 21.0, y + 51.0, spine, 2.6);
            for yy in [24.0, 32.0, 40.0] {
                line(cr, x + 28.0, y + yy, x + 44.0, y + yy, spine, 2.4);
            }
        }
        "image" => {
            let accent = hx(0x4C9FE8, 0.95);
            fill_rrect(cr, x + 10.0, y + 13.0, 44.0, 38.0, 8.0, white);
            fill_circle(cr, x + 22.0, y + 25.0, 4.5, hx(0xFFE27A, 1.0));
            // 山
            cairo_new_path(cr);
            cairo_move_to(cr, x + 15.0, y + 45.0);
            cairo_line_to(cr, x + 28.0, y + 30.0);
            cairo_line_to(cr, x + 37.0, y + 40.0);
            cairo_line_to(cr, x + 43.0, y + 34.0);
            cairo_line_to(cr, x + 50.0, y + 45.0);
            cairo_close_path(cr);
            set_col(cr, accent);
            cairo_fill(cr);
        }
        "exe" => {
            // Windows 程序：四格窗口
            let s = 12.0;
            for (dx, dy) in [(0.0, 0.0), (16.0, 0.0), (0.0, 16.0), (16.0, 16.0)] {
                fill_rrect(cr, x + 18.0 + dx, y + 18.0 + dy, s, s, 3.0, white);
            }
        }
        "apk" => {
            // 安卓机器人头部
            fill_rrect(cr, x + 18.0, y + 26.0, 28.0, 20.0, 9.0, white);
            line(cr, x + 23.0, y + 19.0, x + 20.0, y + 13.0, white, 2.6);
            line(cr, x + 41.0, y + 19.0, x + 44.0, y + 13.0, white, 2.6);
            fill_circle(cr, x + 26.0, y + 34.0, 2.2, hx(0x4B3340, 0.72));
            fill_circle(cr, x + 38.0, y + 34.0, 2.2, hx(0x4B3340, 0.72));
        }
        "install" => {
            // 安装器：向下箭头 + 底座
            fill_rrect(cr, x + 29.0, y + 14.0, 6.0, 22.0, 3.0, white);
            cairo_new_path(cr);
            cairo_move_to(cr, x + 20.0, y + 32.0);
            cairo_line_to(cr, x + 32.0, y + 44.0);
            cairo_line_to(cr, x + 44.0, y + 32.0);
            cairo_close_path(cr);
            set_col(cr, white);
            cairo_fill(cr);
            fill_rrect(cr, x + 16.0, y + 46.0, 32.0, 6.0, 3.0, white);
        }
        "power" => {
            let c = hx(0x8D7783, 0.95);
            cairo_new_path(cr);
            cairo_arc(cr, x + 32.0, y + 34.0, 16.0, -PI * 0.32, PI * 1.32);
            set_col(cr, c);
            cairo_set_line_width(cr, 3.6);
            cairo_stroke(cr);
            line(cr, x + 32.0, y + 15.0, x + 32.0, y + 32.0, c, 3.6);
        }
        _ => {}
    }
}

unsafe fn stress_hlines(cr: *mut c_void, cx: f64, cy: f64, c: Col) {
    // 地球的纬线（两条短横弧）
    for dy in [-7.5f64, 7.5] {
        let half = (19.0f64 * 19.0 - dy * dy).sqrt() - 2.0;
        cairo_new_path(cr);
        cairo_move_to(cr, cx - half, cy + dy);
        cairo_curve_to(cr, cx - half * 0.4, cy + dy + 2.2, cx + half * 0.4, cy + dy + 2.2, cx + half, cy + dy);
        set_col(cr, c);
        cairo_set_line_width(cr, 2.2);
        cairo_stroke(cr);
    }
}

unsafe fn heart(cr: *mut c_void, cx: f64, cy: f64, s: f64, c: Col) {
    cairo_new_path(cr);
    cairo_move_to(cr, cx, cy + s);
    cairo_curve_to(cr, cx - s * 1.5, cy + s * 0.1, cx - s * 0.9, cy - s * 1.1, cx, cy - s * 0.35);
    cairo_curve_to(cr, cx + s * 0.9, cy - s * 1.1, cx + s * 1.5, cy + s * 0.1, cx, cy + s);
    cairo_close_path(cr);
    set_col(cr, c);
    cairo_fill(cr);
}

// ───────────────────────────── 壁纸 ─────────────────────────────

fn wallpaper_names() -> [&'static str; 3] {
    ["莓粉晨光", "薄荷晴空", "暮光葡萄"]
}

unsafe fn hill(cr: *mut c_void, w: f64, h: f64, y0: f64, amp: f64, c: Col) {
    cairo_new_path(cr);
    cairo_move_to(cr, -10.0, y0);
    cairo_curve_to(cr, w * 0.20, y0 - amp, w * 0.36, y0 + amp * 1.4, w * 0.58, y0 + amp * 0.2);
    cairo_curve_to(cr, w * 0.78, y0 - amp, w * 0.92, y0 + amp * 0.9, w + 10.0, y0 + amp * 0.1);
    cairo_line_to(cr, w + 10.0, h + 10.0);
    cairo_line_to(cr, -10.0, h + 10.0);
    cairo_close_path(cr);
    set_col(cr, c);
    cairo_fill(cr);
}

unsafe fn sparkle(cr: *mut c_void, cx: f64, cy: f64, r: f64, c: Col) {
    cairo_new_path(cr);
    cairo_move_to(cr, cx, cy - r);
    cairo_curve_to(cr, cx + r * 0.18, cy - r * 0.18, cx + r * 0.18, cy - r * 0.18, cx + r, cy);
    cairo_curve_to(cr, cx + r * 0.18, cy + r * 0.18, cx + r * 0.18, cy + r * 0.18, cx, cy + r);
    cairo_curve_to(cr, cx - r * 0.18, cy + r * 0.18, cx - r * 0.18, cy + r * 0.18, cx - r, cy);
    cairo_curve_to(cr, cx - r * 0.18, cy - r * 0.18, cx - r * 0.18, cy - r * 0.18, cx, cy - r);
    cairo_close_path(cr);
    set_col(cr, c);
    cairo_fill(cr);
}

unsafe fn draw_wallpaper(cr: *mut c_void, w: f64, h: f64, wp: i32) {
    let s = w.min(h) / 1080.0;
    let (stops, dark): ([(f64, u32); 3], bool) = match wp.rem_euclid(3) {
        0 => ([(0.0, 0xFFE1EE), (0.5, 0xF2E9FF), (1.0, 0xE2F1FF)], false),
        1 => ([(0.0, 0xDDF8EF), (0.5, 0xE4F3FF), (1.0, 0xFFF3E6)], false),
        _ => ([(0.0, 0x2B2740), (0.5, 0x4A3A60), (1.0, 0x7A4E77)], true),
    };
    let pat = cairo_pattern_create_linear(0.0, 0.0, w, h);
    for (off, v) in stops {
        let c = hx(v, 1.0);
        cairo_pattern_add_color_stop_rgba(pat, off, c.0, c.1, c.2, 1.0);
    }
    cairo_set_source(cr, pat);
    cairo_paint(cr);
    cairo_pattern_destroy(pat);

    match wp.rem_euclid(3) {
        0 => {
            fill_circle(cr, w * 0.86, h * 0.16, 200.0 * s, hx(0xFFC9DF, 0.55));
            fill_circle(cr, w * 0.10, h * 0.66, 250.0 * s, hx(0xD3E6FF, 0.60));
            fill_circle(cr, w * 0.63, h * 0.20, 80.0 * s, hx(0xFFF0C4, 0.70));
            fill_circle(cr, w * 0.58, h * 0.74, 150.0 * s, hx(0xFFE6C4, 0.50));
            fill_circle(cr, w * 0.33, h * 0.10, 60.0 * s, hx(0xE3D5FF, 0.60));
            hill(cr, w, h, h * 0.80, 70.0 * s, hx(0xFFC6DC, 0.62));
            hill(cr, w, h, h * 0.88, 55.0 * s, hx(0xCCE1FF, 0.66));
            hill(cr, w, h, h * 0.95, 35.0 * s, hx(0xE5D6FA, 0.72));
            for (px, py, r) in [(0.72, 0.12, 11.0), (0.78, 0.24, 6.0), (0.66, 0.08, 5.0), (0.92, 0.32, 7.0)] {
                sparkle(cr, w * px, h * py, r * s, hx(0xFFFFFF, 0.85));
            }
            text_r(cr, "qianyu OS 1.0.0 · 蒙阴乾羽网络科技有限公司", w - 26.0, h - 24.0, "Noto Sans CJK SC Medium 12px", hx(0xA37F92, 0.72));
        }
        1 => {
            fill_circle(cr, w * 0.84, h * 0.24, 185.0 * s, hx(0xB8EFDC, 0.60));
            fill_circle(cr, w * 0.12, h * 0.22, 120.0 * s, hx(0xFFF0BF, 0.70));
            fill_circle(cr, w * 0.55, h * 0.80, 170.0 * s, hx(0xC8E5FF, 0.60));
            fill_circle(cr, w * 0.40, h * 0.12, 55.0 * s, hx(0xFFFFFF, 0.45));
            hill(cr, w, h, h * 0.82, 65.0 * s, hx(0xB4EAD8, 0.64));
            hill(cr, w, h, h * 0.90, 45.0 * s, hx(0xC9E4FF, 0.66));
            hill(cr, w, h, h * 0.96, 28.0 * s, hx(0xFBE6CD, 0.78));
            for (px, py, r) in [(0.74, 0.10, 9.0), (0.66, 0.20, 6.0), (0.90, 0.34, 6.0)] {
                sparkle(cr, w * px, h * py, r * s, hx(0xFFFFFF, 0.85));
            }
            text_r(cr, "qianyu OS 1.0.0 · 蒙阴乾羽网络科技有限公司", w - 26.0, h - 24.0, "Noto Sans CJK SC Medium 12px", hx(0x7C9C92, 0.78));
        }
        _ => {
            fill_circle(cr, w * 0.82, h * 0.20, 210.0 * s, hx(0x8B6BA8, 0.40));
            fill_circle(cr, w * 0.14, h * 0.70, 230.0 * s, hx(0xFF9EC4, 0.16));
            fill_circle(cr, w * 0.62, h * 0.26, 100.0 * s, hx(0xFFD9A0, 0.14));
            hill(cr, w, h, h * 0.80, 70.0 * s, hx(0x3E3560, 0.80));
            hill(cr, w, h, h * 0.89, 50.0 * s, hx(0x54427A, 0.82));
            hill(cr, w, h, h * 0.96, 30.0 * s, hx(0x8A5D96, 0.85));
            for (px, py, r) in [
                (0.70, 0.10, 9.0), (0.78, 0.22, 6.0), (0.64, 0.18, 5.0), (0.88, 0.30, 6.0), (0.50, 0.08, 5.0),
                (0.30, 0.14, 6.0), (0.18, 0.10, 4.0), (0.92, 0.12, 5.0),
            ] {
                sparkle(cr, w * px, h * py, r * s, hx(0xFFFFFF, 0.82));
            }
            text_r(cr, "qianyu OS 1.0.0 · 蒙阴乾羽网络科技有限公司", w - 26.0, h - 24.0, "Noto Sans CJK SC Medium 12px", hx(0xFFFFFF, 0.58));
        }
    }
    let _ = dark;
}

// ───────────────────────────── 应用定义 ─────────────────────────────

#[derive(Clone, Copy)]
struct IconDef {
    id: &'static str,
    label: &'static str,
    cmd: &'static str,
    c1: u32,
    c2: u32,
}

// 桌面默认只放这四个快捷方式（回收站 / 浏览器 / 文件管理器 / 终端）
const ICONS: [IconDef; 4] = [
    IconDef { id: "trash", label: "回收站", cmd: "qianyu-files --trash", c1: 0xC7DCF7, c2: 0x9DC1EE },
    IconDef { id: "browser", label: "浏览器", cmd: "qianyu-browser", c1: 0xFFC4DA, c2: 0xFF94BE },
    IconDef { id: "files", label: "文件管理器", cmd: "qianyu-files", c1: 0xFFE2A8, c2: 0xFFC35C },
    IconDef { id: "terminal", label: "终端", cmd: "qianyu-terminal", c1: 0x6C6478, c2: 0x3D3747 },
];

#[derive(Clone, Copy, PartialEq)]
enum Act {
    None,
    Start,
    Browser,
    Files,
    Terminal,
    Power,
    Settings,
    Help,
    Wallpaper,
    Trash,
    Reboot,
    Poweroff,
}

#[derive(Clone, Copy)]
struct MenuItem {
    title: &'static str,
    desc: &'static str,
    glyph: &'static str,
    c1: u32,
    c2: u32,
    act: Act,
}

const MENU_ITEMS: [MenuItem; 7] = [
    MenuItem { title: "浏览器", desc: "火狐浏览器 · 中文搜索主页", glyph: "browser", c1: 0xFFC4DA, c2: 0xFF94BE, act: Act::Browser },
    MenuItem { title: "文件管理器", desc: "浏览文件、磁盘与回收站", glyph: "files", c1: 0xFFE2A8, c2: 0xFFC35C, act: Act::Files },
    MenuItem { title: "终端", desc: "命令行终端", glyph: "terminal", c1: 0x6C6478, c2: 0x3D3747, act: Act::Terminal },
    MenuItem { title: "系统设置", desc: "外观、输入法、账户与模块", glyph: "gear", c1: 0xD9CCFF, c2: 0xB39CFF, act: Act::Settings },
    MenuItem { title: "使用手册", desc: "系统介绍与使用教程", glyph: "book", c1: 0xB9EBDD, c2: 0x7FD3BD, act: Act::Help },
    MenuItem { title: "更改壁纸", desc: "切换桌面壁纸风格", glyph: "image", c1: 0xBFE3FF, c2: 0x86C5FF, act: Act::Wallpaper },
    MenuItem { title: "回收站", desc: "查看已删除的文件", glyph: "trash", c1: 0xC7DCF7, c2: 0x9DC1EE, act: Act::Trash },
];

// 桌面图标 / 面板 / 菜单的几何参数
const DESK_X: i32 = 22;
const DESK_Y: i32 = 86;
const DESK_W: i32 = 98;
const DESK_H: i32 = 106;
const DESK_GAP: i32 = 8;

const DESK_COL_ROWS: usize = 5;

fn icon_rect_n(i: usize) -> Rect {
    let col = i / DESK_COL_ROWS;
    let row = i % DESK_COL_ROWS;
    Rect {
        x: DESK_X + col as i32 * (DESK_W + 16),
        y: DESK_Y + row as i32 * (DESK_H + DESK_GAP),
        w: DESK_W,
        h: DESK_H,
    }
}

fn icon_rect(i: usize) -> Rect {
    icon_rect_n(i)
}

fn hit_icon_n(x: f64, y: f64, total: usize) -> Option<usize> {
    for i in 0..total {
        let r = icon_rect_n(i);
        if (x as i32) >= r.x && (x as i32) < r.x + r.w && (y as i32) >= r.y && (y as i32) < r.y + r.h {
            return Some(i);
        }
    }
    None
}

fn hit_icon(x: f64, y: f64) -> Option<usize> {
    hit_icon_n(x, y, ICONS.len())
}

// ── 动态桌面快捷方式（由 qianyu-exe / qianyu-apk 等安装器写入）──
#[derive(Clone)]
struct DynIcon {
    slug: String,
    name: String,
    cmd: String,
    uninst: String,
    icon: String,
}

fn dyn_dir() -> PathBuf {
    let home = std::env::var("HOME").unwrap_or_else(|_| "/root".to_string());
    PathBuf::from(home).join(".local/share/qianyu/desktop")
}

fn dyn_sig() -> Option<(usize, i64)> {
    let d = dyn_dir();
    let rd = fs::read_dir(&d).ok()?;
    let mut n = 0usize;
    let mut latest: i64 = 0;
    for e in rd.flatten() {
        let p = e.path();
        if p.extension().and_then(|s| s.to_str()) != Some("conf") {
            continue;
        }
        n += 1;
        if let Ok(md) = fs::metadata(&p) {
            let t = md.modified().ok().and_then(|m| m.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos() as i64).unwrap_or(0);
            if t > latest {
                latest = t;
            }
        }
    }
    Some((n, latest))
}

fn load_dyns() -> Vec<DynIcon> {
    let mut out: Vec<DynIcon> = Vec::new();
    let d = dyn_dir();
    let mut files: Vec<PathBuf> = Vec::new();
    if let Ok(rd) = fs::read_dir(&d) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().and_then(|s| s.to_str()) == Some("conf") {
                files.push(p);
            }
        }
    }
    files.sort();
    for p in files {
        let txt = match fs::read_to_string(&p) {
            Ok(t) => t,
            Err(_) => continue,
        };
        let mut slug = p.file_stem().and_then(|s| s.to_str()).unwrap_or("").to_string();
        let mut name = String::new();
        let mut cmd = String::new();
        let mut uninst = String::new();
        let mut icon = "exe".to_string();
        for line in txt.lines() {
            let line = line.trim();
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            if let Some(pos) = line.find('=') {
                let k = line[..pos].trim();
                let v = line[pos + 1..].trim().to_string();
                match k {
                    "slug" => slug = v,
                    "name" => name = v,
                    "cmd" => cmd = v,
                    "uninstall" => uninst = v,
                    "icon" => icon = v,
                    _ => {}
                }
            }
        }
        if name.is_empty() || cmd.is_empty() {
            continue;
        }
        out.push(DynIcon { slug, name, cmd, uninst, icon });
    }
    out
}

const PANEL_H: i32 = 52;
const MENU_W: i32 = 336;
const MENU_H: i32 = 510;
const PWR_W: i32 = 200;
const PWR_H: i32 = 136;

// ───────────────────────────── 场景（每帧绘制所需状态） ─────────────────────────────

#[derive(Clone, Copy)]
struct Scene {
    hover_icon: i32,
    hover_panel: i32,
    hover_menu: i32,
    wp: i32,
    year: i32,
    mon: i32,
    mday: i32,
    hour: i32,
    min: i32,
    wday: i32,
}

impl Default for Scene {
    fn default() -> Self {
        Scene { hover_icon: -1, hover_panel: -1, hover_menu: -1, wp: 0, year: 2026, mon: 1, mday: 1, hour: 0, min: 0, wday: 0 }
    }
}

fn now_fields() -> (i32, i32, i32, i32, i32, i32) {
    let mut t: i64 = 0;
    let mut tm: Tm = unsafe { std::mem::zeroed() };
    unsafe {
        time(&mut t);
        localtime_r(&t, &mut tm);
    }
    (tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday, tm.tm_hour, tm.tm_min, tm.tm_wday)
}

const WEEKDAYS: [&str; 7] = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"];

// ───────────────────────────── 桌面图标绘制 ─────────────────────────────

unsafe fn draw_desktop_icons(cr: *mut c_void, sc: &Scene, dyns: &[DynIcon]) {
    let total = ICONS.len() + dyns.len();
    for i in 0..total {
        let (label, c1, c2, glyph): (&str, u32, u32, &str) = if i < ICONS.len() {
            let ic = &ICONS[i];
            (ic.label, ic.c1, ic.c2, ic.id)
        } else {
            let d = &dyns[i - ICONS.len()];
            match d.icon.as_str() {
                "exe" => (&d.name, 0xD9CCFF, 0xA78BFA, "exe"),
                "apk" => (&d.name, 0xBFEFD9, 0x7FD3B8, "apk"),
                "deb" => (&d.name, 0xFFC4DA, 0xFF94BE, "exe"),
                "install" => (&d.name, 0xFFD6B8, 0xFF9EB8, "install"),
                _ => (&d.name, 0xD9CCFF, 0xA78BFA, "exe"),
            }
        };
        let r = icon_rect_n(i);
        let (rx, ry) = (r.x as f64, r.y as f64);
        let hover = sc.hover_icon == i as i32;
        if hover {
            fill_rrect(cr, rx + 4.0, ry + 2.0, (r.w - 8) as f64, (r.h - 4) as f64, 20.0, hx(0xFFFFFF, 0.56));
            stroke_rrect(cr, rx + 4.0, ry + 2.0, (r.w - 8) as f64, (r.h - 4) as f64, 20.0, hx(0xF5BBD2, 0.95), 1.4);
        }
        let ix = rx + ((r.w - 64) / 2) as f64;
        let iy = ry + 9.0;
        // 阴影 + 圆角图标底
        fill_rrect(cr, ix + 1.0, iy + 5.0, 64.0, 64.0, 18.0, hx(0x7A4A62, 0.18));
        grad_rrect(cr, ix, iy, 64.0, 64.0, 18.0, c1, c2);
        // 顶部高光
        fill_rrect(cr, ix + 6.0, iy + 4.0, 52.0, 22.0, 11.0, hx(0xFFFFFF, 0.16));
        draw_glyph(cr, glyph, ix, iy);
        // 文字标签（奶白胶囊底，保证各种壁纸上都清晰；过长名称自动截断）
        let mut lbl = label.to_string();
        if text_size(cr, &lbl, F_BOLD_S).0 as f64 > (r.w - 14) as f64 {
            let mut n = lbl.chars().count();
            while n > 2 && text_size(cr, &format!("{}…", lbl.chars().take(n).collect::<String>()), F_BOLD_S).0 as f64 > (r.w - 14) as f64 {
                n -= 1;
            }
            lbl = format!("{}…", lbl.chars().take(n).collect::<String>());
        }
        let tw = text_size(cr, &lbl, F_BOLD_S).0 as f64;
        let ly = iy + 64.0 + 20.0;
        fill_rrect(cr, rx + r.w as f64 / 2.0 - tw / 2.0 - 9.0, ly - 11.0, tw + 18.0, 22.0, 11.0, hx(0xFFFFFF, 0.66));
        text_c(cr, &lbl, rx + r.w as f64 / 2.0, ly, F_BOLD_S, hx(INK, if hover { 1.0 } else { 0.92 }));
    }
}

// ───────────────────────────── 顶部面板绘制 ─────────────────────────────

unsafe fn draw_panel(cr: *mut c_void, w: f64, h: f64, sc: &Scene) {
    let r = 18.0_f64.min(h / 2.0);
    // 阴影（两层）+ 奶白玻璃
    fill_rrect(cr, 0.0, 5.0, w, h - 6.0, r, hx(0x9A6B86, 0.14));
    fill_rrect(cr, 0.0, 2.0, w, h - 4.0, r, hx(0x8A5C77, 0.10));
    fill_rrect(cr, 0.0, 0.0, w, h - 2.0, r, hx(0xFFFFFF, 0.90));
    stroke_rrect(cr, 0.5, 0.5, w - 1.0, h - 3.0, r, hx(PINK_LINE, 0.95), 1.0);

    let cy = (h - 2.0) / 2.0;

    // 开始按钮
    let start_hover = sc.hover_panel == 0;
    if start_hover {
        fill_rrect(cr, 8.0, 7.0, 100.0, 36.0, 18.0, hx(PINK_SOFT, 1.0));
        stroke_rrect(cr, 8.0, 7.0, 100.0, 36.0, 18.0, hx(0xF7B7CF, 0.95), 1.2);
    }
    // logo 圆：莓粉渐变 + 白色「乾」
    fill_circle(cr, 30.0, cy + 1.0, 15.0, hx(0xF2A2C0, 0.35));
    grad_rrect(cr, 15.0, cy - 14.0, 30.0, 30.0, 15.0, 0xFF9CC2, 0xFFC2A0);
    text_c(cr, "乾", 30.0, cy + 0.5, "Noto Sans CJK SC Bold 15px", hx(0xFFFFFF, 0.98));
    text_l(cr, "开始", 53.0, cy, F_BOLD, hx(INK, 0.95));

    // 快捷启动图标
    let quick: [(&str, Act, u32, u32); 3] = [
        ("browser", Act::Browser, 0xFFC4DA, 0xFF94BE),
        ("files", Act::Files, 0xFFE2A8, 0xFFC35C),
        ("terminal", Act::Terminal, 0x6C6478, 0x3D3747),
    ];
    for (i, (g, _, c1, c2)) in quick.iter().enumerate() {
        let x0 = 118.0 + i as f64 * 44.0;
        let c = (x0 + 18.0, cy + 1.0);
        if sc.hover_panel == 1 + i as i32 {
            fill_circle(cr, c.0, c.1, 20.0, hx(0xFFF0F6, 1.0));
        }
        grad_rrect(cr, c.0 - 17.0, c.1 - 17.0, 34.0, 34.0, 17.0, *c1, *c2);
        cairo_save(cr);
        cairo_translate(cr, c.0 - 17.0, c.1 - 17.0);
        cairo_scale(cr, 34.0 / 64.0, 34.0 / 64.0);
        draw_glyph(cr, g, 0.0, 0.0);
        cairo_restore(cr);
        if sc.hover_panel == 1 + i as i32 {
            stroke_circle(cr, c.0, c.1, 18.5, hx(0xF3A7C4, 0.95), 1.5);
        }
    }

    // 居中日期时间
    let wd = WEEKDAYS[(sc.wday.rem_euclid(7)) as usize];
    let mid = format!("{}年{}月{}日 {}  ·  {:02}:{:02}", sc.year, sc.mon, sc.mday, wd, sc.hour, sc.min);
    let ccol = text_c(cr, &mid, w / 2.0 + 16.0, cy, F_MED, hx(INK, 0.92));

    // 右侧「中文」输入法指示 + 电源按钮
    let pill_x = w - 128.0;
    fill_rrect(cr, pill_x, cy - 13.0, 56.0, 26.0, 13.0, hx(0xFFF0F6, 0.95));
    stroke_rrect(cr, pill_x, cy - 13.0, 56.0, 26.0, 13.0, hx(PINK_LINE, 0.95), 1.0);
    text_c(cr, "中文", pill_x + 28.0, cy, F_MED_S, hx(0xB24F7C, 0.98));

    let pc = (w - 40.0, cy + 1.0);
    let p_hover = sc.hover_panel == 4;
    if p_hover {
        fill_circle(cr, pc.0, pc.1, 18.0, hx(PINK_SOFT, 1.0));
    }
    draw_power_small(cr, pc.0, pc.1, if p_hover { hx(0xE0567F, 0.98) } else { hx(INK2, 0.95) });

    let _ = ccol;
}

unsafe fn draw_power_small(cr: *mut c_void, cx: f64, cy: f64, c: Col) {
    cairo_new_path(cr);
    cairo_arc(cr, cx, cy + 1.5, 8.0, -PI * 0.32, PI * 1.32);
    set_col(cr, c);
    cairo_set_line_width(cr, 2.2);
    cairo_set_line_cap(cr, 1);
    cairo_stroke(cr);
    line(cr, cx, cy - 8.0, cx, cy + 0.5, c, 2.2);
}

fn hit_panel(w: f64, x: f64, y: f64) -> Option<i32> {
    if x >= 8.0 && x <= 108.0 && y >= 7.0 && y <= 43.0 {
        return Some(0);
    }
    for i in 0..3 {
        let x0 = 118.0 + i as f64 * 44.0;
        if x >= x0 && x <= x0 + 36.0 && y >= 8.0 && y <= 44.0 {
            return Some(1 + i as i32);
        }
    }
    let dx = x - (w - 40.0);
    let dy = y - 27.0;
    if dx * dx + dy * dy <= 20.0 * 20.0 {
        return Some(4);
    }
    None
}

// ───────────────────────────── 开始菜单绘制 ─────────────────────────────

unsafe fn draw_menu_start(cr: *mut c_void, w: f64, h: f64, sc: &Scene) {
    let r = 22.0;
    fill_rrect(cr, 0.0, 6.0, w, h - 8.0, r, hx(0x7A4A62, 0.16));
    fill_rrect(cr, 0.0, 2.0, w, h - 6.0, r, hx(0x7A4A62, 0.10));
    fill_rrect(cr, 0.0, 0.0, w, h - 4.0, r, hx(0xFFFBFD, 0.985));
    stroke_rrect(cr, 0.5, 0.5, w - 1.0, h - 5.0, r, hx(0xF6D3E2, 0.95), 1.0);

    // 顶部品牌区
    grad_rrect(cr, 20.0, 18.0, 42.0, 42.0, 21.0, 0xFF9CC2, 0xFFC2A0);
    text_c(cr, "乾", 41.0, 39.5, "Noto Sans CJK SC Bold 20px", hx(0xFFFFFF, 1.0));
    text_l(cr, "乾羽系统", 74.0, 30.0, "Noto Sans CJK SC Bold 17px", hx(INK, 1.0));
    text_l(cr, &format!("qianyu {} · 现代可爱简约", VERSION), 74.0, 51.0, F_DESC, hx(INK2, 0.95));
    line(cr, 20.0, 76.0, w - 20.0, 76.0, hx(0xF4DFE8, 1.0), 1.0);

    // 应用列表
    for (i, it) in MENU_ITEMS.iter().enumerate() {
        let y = 84.0 + i as f64 * 54.0;
        if sc.hover_menu == i as i32 {
            fill_rrect(cr, 12.0, y + 3.0, w - 24.0, 48.0, 14.0, hx(0xFFE7F0, 1.0));
        }
        let (cx, cy) = (44.0, y + 27.0);
        fill_circle(cr, cx, cy + 1.5, 18.0, hx(0xC99AB4, 0.20));
        grad_rrect(cr, cx - 18.0, cy - 18.0, 36.0, 36.0, 18.0, it.c1, it.c2);
        cairo_save(cr);
        cairo_translate(cr, cx - 18.0, cy - 18.0);
        cairo_scale(cr, 36.0 / 64.0, 36.0 / 64.0);
        draw_glyph(cr, it.glyph, 0.0, 0.0);
        cairo_restore(cr);
        text_l(cr, it.title, 74.0, y + 19.0, F_BOLD, hx(INK, 0.98));
        text_l(cr, it.desc, 74.0, y + 37.0, F_DESC, hx(INK2, 0.95));
    }

    // 底部按钮：重启 / 关机
    line(cr, 20.0, 466.0, w - 20.0, 466.0, hx(0xF4DFE8, 1.0), 1.0);
    let bw = 146.0;
    fill_rrect(cr, 16.0, 474.0, bw, 28.0, 14.0, hx(0xFFF0F6, 1.0));
    stroke_rrect(cr, 16.0, 474.0, bw, 28.0, 14.0, hx(PINK_LINE, 1.0), 1.0);
    text_c(cr, "重启电脑", 16.0 + bw / 2.0, 488.0, F_MED_S, hx(0x9A5878, 0.98));
    fill_rrect(cr, w - 16.0 - bw, 474.0, bw, 28.0, 14.0, hx(0xFFDCE9, 1.0));
    text_c(cr, "关机", w - 16.0 - bw / 2.0, 488.0, "Noto Sans CJK SC Bold 12px", hx(0xC2456E, 0.98));
}

fn hit_menu_start(w: f64, x: f64, y: f64) -> Act {
    for i in 0..MENU_ITEMS.len() {
        let yy = 84.0 + i as f64 * 54.0;
        if x >= 12.0 && x <= w - 12.0 && y >= yy + 3.0 && y <= yy + 51.0 {
            return MENU_ITEMS[i].act;
        }
    }
    let bw = 146.0;
    if x >= 16.0 && x <= 16.0 + bw && y >= 474.0 && y <= 502.0 {
        return Act::Reboot;
    }
    if x >= w - 16.0 - bw && x <= w - 16.0 && y >= 474.0 && y <= 502.0 {
        return Act::Poweroff;
    }
    Act::None
}

unsafe fn draw_menu_power(cr: *mut c_void, w: f64, h: f64, sc: &Scene) {
    let r = 18.0;
    fill_rrect(cr, 0.0, 5.0, w, h - 7.0, r, hx(0x7A4A62, 0.16));
    fill_rrect(cr, 0.0, 0.0, w, h - 4.0, r, hx(0xFFFBFD, 0.985));
    stroke_rrect(cr, 0.5, 0.5, w - 1.0, h - 5.0, r, hx(0xF6D3E2, 0.95), 1.0);
    let rows: [(&str, Act, u32, u32); 2] = [
        ("重启电脑", Act::Reboot, 0xD9CCFF, 0xB39CFF),
        ("关机", Act::Poweroff, 0xFFC4DA, 0xFF94BE),
    ];
    for (i, (label, _, c1, c2)) in rows.iter().enumerate() {
        let y = 14.0 + i as f64 * 52.0;
        if sc.hover_menu == i as i32 {
            fill_rrect(cr, 10.0, y + 2.0, w - 20.0, 46.0, 13.0, hx(0xFFE7F0, 1.0));
        }
        let (cx, cy) = (40.0, y + 25.0);
        grad_rrect(cr, cx - 16.0, cy - 16.0, 32.0, 32.0, 16.0, *c1, *c2);
        if i == 0 {
            // 重启：环形箭头
            let c = hx(0xFFFFFF, 0.96);
            cairo_new_path(cr);
            cairo_arc(cr, cx, cy, 7.5, -PI * 0.35, PI * 1.35);
            set_col(cr, c);
            cairo_set_line_width(cr, 2.4);
            cairo_stroke(cr);
            line(cr, cx + 5.0, cy - 8.5, cx + 9.5, cy - 5.0, c, 2.4);
            line(cr, cx + 9.5, cy - 5.0, cx + 5.0, cy - 1.5, c, 2.4);
        } else {
            cairo_save(cr);
            cairo_translate(cr, cx - 16.0, cy - 16.0);
            cairo_scale(cr, 32.0 / 64.0, 32.0 / 64.0);
            draw_glyph(cr, "power", 0.0, 0.0);
            cairo_restore(cr);
        }
        text_l(cr, label, 68.0, cy, F_BOLD, hx(INK, 0.98));
    }
}

fn hit_menu_power(w: f64, x: f64, y: f64) -> Act {
    if x >= 10.0 && x <= w - 10.0 {
        if y >= 16.0 && y <= 64.0 {
            return Act::Reboot;
        }
        if y >= 68.0 && y <= 116.0 {
            return Act::Poweroff;
        }
    }
    Act::None
}

// ───────────────────────────── Wayland 客户端（手写线协议） ─────────────────────────────

#[derive(Clone, Copy, PartialEq, Debug)]
enum Obj {
    Display,
    Registry,
    Callback,
    Compositor,
    Shm,
    ShmPool,
    Buffer,
    Surface,
    Region,
    Seat,
    Pointer,
    WmBase,
    LayerShell,
    LayerSurface,
    Unknown,
}

#[derive(Debug)]
enum Ev {
    Global(String, u32, u32),
    CallbackDone(u32),
    Ping(u32, u32),
    Configure { obj: u32, serial: u32, w: u32, h: u32 },
    Closed(u32),
    Release(u32),
    Caps(u32),
    Enter { surface: u32, x: f64, y: f64 },
    Leave { surface: u32 },
    Motion { x: f64, y: f64 },
    Button { button: u32, state: u32 },
    Error(String),
}

fn rd_u32(p: &[u8], o: usize) -> u32 {
    u32::from_le_bytes([p[o], p[o + 1], p[o + 2], p[o + 3]])
}
fn rd_str(p: &[u8], o: usize) -> (String, usize) {
    let len = rd_u32(p, o) as usize;
    let end = (o + 4 + len).min(p.len());
    let s = String::from_utf8_lossy(&p[o + 4..end.saturating_sub(1)]).to_string();
    let adv = (4 + len + 3) & !3;
    (s, o + adv)
}
fn rd_fixed(p: &[u8], o: usize) -> f64 {
    rd_u32(p, o) as i32 as f64 / 256.0
}

fn strb(s: &str) -> Vec<u8> {
    let b = s.as_bytes();
    let mut v = Vec::with_capacity(b.len() + 8);
    v.extend(((b.len() + 1) as u32).to_le_bytes());
    v.extend(b);
    v.push(0);
    while v.len() % 4 != 0 {
        v.push(0);
    }
    v
}

struct Wl {
    stream: UnixStream,
    next_id: u32,
    objs: HashMap<u32, Obj>,
    rbuf: Vec<u8>,
    pending: Vec<Ev>,
    compositor: u32,
    shm: u32,
    seat: u32,
    pointer: u32,
    layer_shell: u32,
    wm_base: u32,
    formats: Vec<u32>,
}

impl Wl {
    fn connect() -> Result<Wl, String> {
        let dir = std::env::var("XDG_RUNTIME_DIR").map_err(|_| "未设置 XDG_RUNTIME_DIR".to_string())?;
        let name = std::env::var("WAYLAND_DISPLAY").unwrap_or_else(|_| "wayland-0".to_string());
        let path = format!("{}/{}", dir, name);
        let stream = UnixStream::connect(&path).map_err(|e| format!("连接 Wayland 显示服务 {} 失败: {}", path, e))?;
        let _ = stream.set_nonblocking(true);
        let mut objs = HashMap::new();
        objs.insert(1, Obj::Display);
        objs.insert(2, Obj::Registry);
        // 注意：libwayland 服务端要求客户端对象 id 从 1 起连续递增（wl_map_reserve_new），
        // 所以这里从 3 开始逐个分配，不能跳号。
        let mut wl = Wl {
            stream,
            next_id: 3,
            objs,
            rbuf: Vec::with_capacity(8192),
            pending: Vec::new(),
            compositor: 0,
            shm: 0,
            seat: 0,
            pointer: 0,
            layer_shell: 0,
            wm_base: 0,
            formats: Vec::new(),
        };
        // wl_display.get_registry(new_id = 2)
        wl.write_msg(1, 1, &2u32.to_le_bytes());
        Ok(wl)
    }

    fn alloc(&mut self, kind: Obj) -> u32 {
        let id = self.next_id;
        self.next_id += 1;
        self.objs.insert(id, kind);
        id
    }

    fn write_msg(&mut self, obj: u32, opcode: u16, body: &[u8]) {
        let size = (8 + body.len()) as u32;
        let mut m = Vec::with_capacity(size as usize);
        m.extend(obj.to_le_bytes());
        m.extend(((size << 16) | opcode as u32).to_le_bytes());
        m.extend(body);
        if let Err(e) = self.stream.write_all(&m) {
            log_app(&format!("发送失败 obj={} op={} 错误={:?}", obj, opcode, e.kind()));
        }
    }

    fn write_msg_fd(&mut self, obj: u32, opcode: u16, body: &[u8], fd: RawFd) {
        let size = (8 + body.len()) as u32;
        let mut m = Vec::with_capacity(size as usize);
        m.extend(obj.to_le_bytes());
        m.extend(((size << 16) | opcode as u32).to_le_bytes());
        m.extend(body);
        let mut iov = IoVec { iov_base: m.as_ptr() as *mut c_void, iov_len: m.len() };
        let mut cbuf = [0u8; 24];
        unsafe {
            let hdr = cbuf.as_mut_ptr() as *mut CmsgHdr;
            (*hdr).cmsg_len = 20;
            (*hdr).cmsg_level = 1; // SOL_SOCKET
            (*hdr).cmsg_type = 1; // SCM_RIGHTS
            *(cbuf.as_mut_ptr().add(16) as *mut i32) = fd;
            let msgh = MsgHdr {
                msg_name: null_mut(),
                msg_namelen: 0,
                msg_iov: &mut iov,
                msg_iovlen: 1,
                msg_control: cbuf.as_mut_ptr() as *mut c_void,
                msg_controllen: 24,
                msg_flags: 0,
            };
            let _r = sendmsg(self.stream.as_raw_fd(), &msgh, 0);
            if _r < 0 {
                log_app(&format!("sendmsg(fd) 失败 obj={} op={} ret={}", obj, opcode, _r));
            }
        }
    }

    // ── 高层协议请求 ──
    fn registry_bind(&mut self, name: u32, iface: &str, ver: u32) {
        let (kind, want) = match iface {
            "wl_compositor" => (Obj::Compositor, 4),
            "wl_shm" => (Obj::Shm, 1),
            "wl_seat" => (Obj::Seat, 1),
            "xdg_wm_base" => (Obj::WmBase, 1),
            "zwlr_layer_shell_v1" => (Obj::LayerShell, 3),
            _ => return,
        };
        let v = ver.min(want);
        let id = self.alloc(kind);
        let mut b = Vec::new();
        b.extend(name.to_le_bytes());
        b.extend(strb(iface));
        b.extend(v.to_le_bytes());
        b.extend(id.to_le_bytes());
        self.write_msg(2, 0, &b);
        match kind {
            Obj::Compositor => self.compositor = id,
            Obj::Shm => self.shm = id,
            Obj::Seat => self.seat = id,
            Obj::WmBase => self.wm_base = id,
            Obj::LayerShell => self.layer_shell = id,
            _ => {}
        }
    }

    fn display_sync(&mut self, cb: u32) {
        self.write_msg(1, 0, &cb.to_le_bytes());
    }

    fn create_surface(&mut self) -> u32 {
        let id = self.alloc(Obj::Surface);
        self.write_msg(self.compositor, 0, &id.to_le_bytes());
        id
    }
    fn create_region(&mut self) -> u32 {
        let id = self.alloc(Obj::Region);
        self.write_msg(self.compositor, 1, &id.to_le_bytes());
        id
    }
    fn region_add(&mut self, r: u32, x: i32, y: i32, w: i32, h: i32) {
        let mut b = Vec::new();
        for v in [x, y, w, h] {
            b.extend(v.to_le_bytes());
        }
        self.write_msg(r, 1, &b);
    }
    fn region_destroy(&mut self, r: u32) {
        self.write_msg(r, 0, &[]);
        self.objs.remove(&r);
    }
    fn surface_attach(&mut self, s: u32, buf: u32, x: i32, y: i32) {
        let mut b = Vec::new();
        b.extend(buf.to_le_bytes());
        b.extend(x.to_le_bytes());
        b.extend(y.to_le_bytes());
        self.write_msg(s, 1, &b);
    }
    fn surface_damage(&mut self, s: u32, x: i32, y: i32, w: i32, h: i32) {
        let mut b = Vec::new();
        for v in [x, y, w, h] {
            b.extend(v.to_le_bytes());
        }
        self.write_msg(s, 2, &b);
    }
    fn surface_set_input_region(&mut self, s: u32, r: u32) {
        self.write_msg(s, 5, &r.to_le_bytes());
    }
    fn surface_commit(&mut self, s: u32) {
        self.write_msg(s, 6, &[]);
    }
    fn surface_destroy(&mut self, s: u32) {
        self.write_msg(s, 0, &[]);
        self.objs.remove(&s);
    }
    fn create_buffer(&mut self, fd: RawFd, w: i32, h: i32) -> u32 {
        let stride = w * 4;
        let size = (stride as i64) * (h as i64);
        let pool = self.alloc(Obj::ShmPool);
        let mut b = Vec::new();
        b.extend(pool.to_le_bytes());
        b.extend((size as i32).to_le_bytes());
        self.write_msg_fd(self.shm, 0, &b, fd);
        let buf = self.alloc(Obj::Buffer);
        let mut b2 = Vec::new();
        b2.extend(buf.to_le_bytes());
        for v in [0i32, w, h, stride] {
            b2.extend(v.to_le_bytes());
        }
        b2.extend(0u32.to_le_bytes()); // ARGB8888
        self.write_msg(pool, 0, &b2);
        self.write_msg(pool, 1, &[]);
        self.objs.remove(&pool);
        buf
    }
    fn buffer_destroy(&mut self, b: u32) {
        self.write_msg(b, 0, &[]);
        self.objs.remove(&b);
    }
    fn get_pointer(&mut self) {
        let id = self.alloc(Obj::Pointer);
        self.pointer = id;
        self.write_msg(self.seat, 0, &id.to_le_bytes());
    }
    fn wm_pong(&mut self, serial: u32) {
        self.write_msg(self.wm_base, 3, &serial.to_le_bytes());
    }
    fn layer_get_surface(&mut self, surface: u32, layer: u32, ns: &str) -> u32 {
        let id = self.alloc(Obj::LayerSurface);
        let mut b = Vec::new();
        b.extend(id.to_le_bytes());
        b.extend(surface.to_le_bytes());
        b.extend(0u32.to_le_bytes()); // output = NULL
        b.extend(layer.to_le_bytes());
        b.extend(strb(ns));
        self.write_msg(self.layer_shell, 0, &b);
        id
    }
    fn ls_size(&mut self, ls: u32, w: u32, h: u32) {
        let mut b = Vec::new();
        b.extend(w.to_le_bytes());
        b.extend(h.to_le_bytes());
        self.write_msg(ls, 0, &b);
    }
    fn ls_anchor(&mut self, ls: u32, a: u32) {
        self.write_msg(ls, 1, &a.to_le_bytes());
    }
    fn ls_exclusive(&mut self, ls: u32, z: i32) {
        self.write_msg(ls, 2, &z.to_le_bytes());
    }
    fn ls_margin(&mut self, ls: u32, top: i32, right: i32, bottom: i32, left: i32) {
        let mut b = Vec::new();
        for v in [top, right, bottom, left] {
            b.extend(v.to_le_bytes());
        }
        self.write_msg(ls, 3, &b);
    }
    fn ls_keyboard(&mut self, ls: u32, k: u32) {
        self.write_msg(ls, 4, &k.to_le_bytes());
    }
    fn ls_ack(&mut self, ls: u32, serial: u32) {
        self.write_msg(ls, 6, &serial.to_le_bytes());
    }
    fn ls_destroy(&mut self, ls: u32) {
        self.write_msg(ls, 7, &[]);
        self.objs.remove(&ls);
    }

    // ── 事件读取与解码 ──
    fn read_some(&mut self, timeout_ms: i32) {
        let fd = self.stream.as_raw_fd();
        let mut pfd = PollFd { fd, events: 1, revents: 0 };
        let r = unsafe { poll(&mut pfd as *mut PollFd, 1, timeout_ms) };
        if r <= 0 {
            return;
        }
        let mut tmp = [0u8; 8192];
        for _ in 0..16 {
            match self.stream.read(&mut tmp) {
                Ok(0) => break,
                Ok(n) => {
                    self.rbuf.extend_from_slice(&tmp[..n]);
                    if n < tmp.len() {
                        // 还有数据就继续读，直到 WouldBlock
                    }
                }
                Err(ref e) if e.kind() == std::io::ErrorKind::WouldBlock || e.kind() == std::io::ErrorKind::TimedOut => break,
                Err(_) => break,
            }
        }
        self.parse();
    }

    fn parse(&mut self) {
        loop {
            if self.rbuf.len() < 8 {
                break;
            }
            let obj = rd_u32(&self.rbuf, 0);
            let word = rd_u32(&self.rbuf, 4);
            let size = (word >> 16) as usize;
            let opcode = (word & 0xffff) as u16;
            if size < 8 {
                self.rbuf.clear();
                break;
            }
            if self.rbuf.len() < size {
                break;
            }
            let payload: Vec<u8> = self.rbuf[8..size].to_vec();
            self.rbuf.drain(..size);
            let kind = *self.objs.get(&obj).unwrap_or(&Obj::Unknown);
            match kind {
                Obj::Registry => match opcode {
                    0 => {
                        let name = rd_u32(&payload, 0);
                        let (iface, o) = rd_str(&payload, 4);
                        let ver = rd_u32(&payload, o);
                        self.pending.push(Ev::Global(iface, name, ver));
                    }
                    _ => {}
                },
                Obj::Callback => {
                    if opcode == 0 {
                        self.pending.push(Ev::CallbackDone(obj));
                    }
                }
                Obj::WmBase => {
                    if opcode == 0 {
                        let serial = rd_u32(&payload, 0);
                        self.pending.push(Ev::Ping(obj, serial));
                    }
                }
                Obj::LayerSurface => match opcode {
                    0 => {
                        let serial = rd_u32(&payload, 0);
                        let w = rd_u32(&payload, 4);
                        let h = rd_u32(&payload, 8);
                        self.pending.push(Ev::Configure { obj, serial, w, h });
                    }
                    1 => self.pending.push(Ev::Closed(obj)),
                    _ => {}
                },
                Obj::Shm => {
                    if opcode == 0 {
                        self.formats.push(rd_u32(&payload, 0));
                    }
                }
                Obj::Buffer => {
                    if opcode == 0 {
                        self.pending.push(Ev::Release(obj));
                    }
                }
                Obj::Seat => {
                    if opcode == 0 {
                        self.pending.push(Ev::Caps(rd_u32(&payload, 0)));
                    }
                }
                Obj::Pointer => match opcode {
                    0 => {
                        let surface = rd_u32(&payload, 4);
                        let x = rd_fixed(&payload, 8);
                        let y = rd_fixed(&payload, 12);
                        self.pending.push(Ev::Enter { surface, x, y });
                    }
                    1 => {
                        let surface = rd_u32(&payload, 4);
                        self.pending.push(Ev::Leave { surface });
                    }
                    2 => {
                        let x = rd_fixed(&payload, 4);
                        let y = rd_fixed(&payload, 8);
                        self.pending.push(Ev::Motion { x, y });
                    }
                    3 => {
                        let button = rd_u32(&payload, 8);
                        let state = rd_u32(&payload, 12);
                        self.pending.push(Ev::Button { button, state });
                    }
                    _ => {}
                },
                Obj::Display => {
                    if opcode == 0 {
                        let (msg, _) = rd_str(&payload, 8);
                        self.pending.push(Ev::Error(msg));
                    }
                }
                _ => {}
            }
            if let Obj::Unknown = kind {
                log_app(&format!("未识别对象事件 obj={} opcode={} size={}", obj, opcode, size));
            }
        }
    }

    fn roundtrip(&mut self) {
        let cb = self.alloc(Obj::Callback);
        self.display_sync(cb);
        let mut done = false;
        let mut guard = 0;
        while !done && guard < 2000 {
            guard += 1;
            self.read_some(300);
            if let Some(pos) = self.pending.iter().position(|e| matches!(e, Ev::CallbackDone(id) if *id == cb)) {
                self.pending.remove(pos);
                done = true;
            }
        }
        self.objs.remove(&cb);
    }
}

// ───────────────────────────── 图层表面 ─────────────────────────────

#[derive(Clone, Copy)]
struct Rect {
    x: i32,
    y: i32,
    w: i32,
    h: i32,
}

struct Buffer {
    id: u32,
    ptr: *mut u8,
    size: usize,
    w: i32,
    h: i32,
    busy: bool,
    pending_destroy: bool,
}

#[derive(Clone)]
enum InputMode {
    Full,
    Rects(Vec<Rect>),
}

struct LS {
    wl_surface: u32,
    layer: u32,
    w: i32,
    h: i32,
    want_w: i32,
    want_h: i32,
    configured: bool,
    alive: bool,
    buffers: Vec<Buffer>,
    dirty: bool,
    input: InputMode,
    input_dirty: bool,
}

fn memfd(size: usize) -> i32 {
    let name = CString::new("qianyu-desktop").unwrap();
    unsafe { memfd_create(name.as_ptr(), 1) }
}

fn new_buffer(wl: &mut Wl, w: i32, h: i32) -> Option<Buffer> {
    let size = (w as usize) * 4 * (h as usize);
    if size == 0 {
        return None;
    }
    let fd = memfd(size);
    if fd < 0 {
        return None;
    }
    unsafe {
        ftruncate(fd, size as i64);
        let ptr = mmap(null_mut(), size, 3, 1, fd, 0);
        if ptr as isize == -1 {
            close(fd);
            return None;
        }
        let id = wl.create_buffer(fd, w, h);
        close(fd);
        Some(Buffer { id, ptr: ptr as *mut u8, size, w, h, busy: false, pending_destroy: false })
    }
}

fn free_buffer(wl: &mut Wl, b: &Buffer) {
    wl.buffer_destroy(b.id);
    unsafe {
        munmap(b.ptr as *mut c_void, b.size);
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Kind {
    Desktop,
    Panel,
    MenuStart,
    MenuPower,
    MenuCtx(i32),
}

impl LS {
    fn create(
        wl: &mut Wl,
        layer: u32,
        anchor: u32,
        want_w: i32,
        want_h: i32,
        excl: i32,
        margins: (i32, i32, i32, i32),
        ns: &str,
        input: InputMode,
    ) -> LS {
        let s = wl.create_surface();
        let ls = wl.layer_get_surface(s, layer, ns);
        log_app(&format!("创建图层 ns={} surface={} layer={} 请求={}x{} anchor={} excl={} 边距={:?}", ns, s, ls, want_w, want_h, anchor, excl, margins));
        wl.ls_size(ls, want_w as u32, want_h as u32);
        wl.ls_anchor(ls, anchor);
        wl.ls_exclusive(ls, excl);
        wl.ls_margin(ls, margins.0, margins.1, margins.2, margins.3);
        wl.ls_keyboard(ls, 0);
        wl.surface_commit(s);
        LS {
            wl_surface: s,
            layer: ls,
            w: want_w,
            h: want_h,
            want_w,
            want_h,
            configured: false,
            alive: true,
            buffers: Vec::new(),
            dirty: true,
            input,
            input_dirty: true,
        }
    }

    fn release(&mut self, wl: &mut Wl, buf_id: u32) {
        let mut destroy_now = false;
        for b in self.buffers.iter_mut() {
            if b.id == buf_id {
                b.busy = false;
                if b.pending_destroy {
                    b.pending_destroy = false;
                    destroy_now = true;
                }
            }
        }
        if destroy_now {
            let mut keep = Vec::new();
            for b in self.buffers.drain(..) {
                if b.id == buf_id {
                    free_buffer(wl, &b);
                } else {
                    keep.push(b);
                }
            }
            self.buffers = keep;
        }
    }

    fn destroy(&mut self, wl: &mut Wl) {
        if !self.alive {
            return;
        }
        self.alive = false;
        wl.ls_destroy(self.layer);
        wl.surface_destroy(self.wl_surface);
        for b in self.buffers.iter_mut() {
            if !b.busy {
                b.pending_destroy = true;
            }
        }
        let mut keep = Vec::new();
        for b in self.buffers.drain(..) {
            if b.busy {
                keep.push(b);
            } else {
                free_buffer(wl, &b);
            }
        }
        self.buffers = keep;
    }
}

// ───────────────────────────── 渲染 ─────────────────────────────

fn render_ls(wl: &mut Wl, ls: &mut LS, kind: Kind, sc: &Scene, dyns: &[DynIcon]) {
    if !ls.alive || !ls.configured || !ls.dirty {
        return;
    }
    let (w, h) = (ls.w, ls.h);
    if w <= 0 || h <= 0 {
        return;
    }
    // 找一个尺寸匹配且空闲的缓冲
    let mut idx = ls.buffers.iter().position(|b| !b.busy && !b.pending_destroy && b.w == w && b.h == h);
    if idx.is_none() {
        // 清理已标记销毁的旧缓冲
        let mut keep = Vec::new();
        for b in ls.buffers.drain(..) {
            if b.pending_destroy && !b.busy {
                free_buffer(wl, &b);
            } else {
                keep.push(b);
            }
        }
        ls.buffers = keep;
        let live = ls.buffers.iter().filter(|b| b.busy).count();
        if live < 4 && ls.buffers.len() < 8 {
            if let Some(nb) = new_buffer(wl, w, h) {
                ls.buffers.push(nb);
                idx = Some(ls.buffers.len() - 1);
            }
        }
    }
    let idx = match idx {
        Some(i) => i,
        None => return, // 等下一次重绘
    };
    let (ptr, bid) = (ls.buffers[idx].ptr, ls.buffers[idx].id);
    unsafe {
        let surf = cairo_image_surface_create_for_data(ptr, 0, w, h, w * 4);
        let cr = cairo_create(surf);
        // 清为全透明
        cairo_set_operator(cr, 0); // CLEAR
        cairo_paint(cr);
        cairo_set_operator(cr, 2); // OVER
        cairo_set_line_cap(cr, 1);
        cairo_set_line_join(cr, 1);
        match kind {
            Kind::Desktop => {
                draw_wallpaper(cr, w as f64, h as f64, sc.wp);
                draw_desktop_icons(cr, sc, dyns);
            }
            Kind::Panel => draw_panel(cr, w as f64, h as f64, sc),
            Kind::MenuStart => draw_menu_start(cr, w as f64, h as f64, sc),
            Kind::MenuPower => draw_menu_power(cr, w as f64, h as f64, sc),
            Kind::MenuCtx(icon) => draw_menu_ctx(cr, w as f64, h as f64, sc, icon, dyns),
        }
        cairo_destroy(cr);
        cairo_surface_flush(surf);
        cairo_surface_destroy(surf);
    }
    ls.buffers[idx].busy = true;
    wl.surface_attach(ls.wl_surface, bid, 0, 0);
    wl.surface_damage(ls.wl_surface, 0, 0, w, h);
    if ls.input_dirty {
        match &ls.input {
            InputMode::Full => {
                wl.surface_set_input_region(ls.wl_surface, 0);
            }
            InputMode::Rects(rs) => {
                let region = wl.create_region();
                for r in rs {
                    wl.region_add(region, r.x, r.y, r.w, r.h);
                }
                wl.surface_set_input_region(ls.wl_surface, region);
                wl.region_destroy(region);
            }
        }
        ls.input_dirty = false;
    }
    // 为桌面壳第一帧申请 frame 回调：合成器真正呈现后写就绪标记，
    // qianyu-session 据此判断图形渲染是否正常（异常时自动切换 pixman 渲染器）。
    let send_frame_cb = !FIRST_FRAME_SENT.swap(true, Ordering::Relaxed);
    let mut frame_cb = 0u32;
    if send_frame_cb {
        frame_cb = wl.alloc(Obj::Callback);
        wl.write_msg(ls.wl_surface, 3, &frame_cb.to_le_bytes());
    }
    wl.surface_commit(ls.wl_surface);
    if send_frame_cb {
        FIRST_FRAME_CB.store(frame_cb, Ordering::Relaxed);
    }
    ls.dirty = false;
}

// ───────────────────────────── 应用主体 ─────────────────────────────

#[derive(Clone, Copy, PartialEq)]
enum MenuKind {
    Start,
    Power,
    Ctx { x: i32, y: i32, icon: i32 },
}

// 桌面右键菜单（全中文）：空白处 5 项、桌面图标上 3 项
const CTX_W: i32 = 236;
const CTX_ROW: i32 = 46;
const CTX_PAD: i32 = 10;
const CTX_DESKTOP: [&str; 5] = ["更换壁纸", "打开终端", "打开文件管理器", "系统设置", "刷新桌面"];
const CTX_ICON: [&str; 3] = ["打开", "属性", "刷新桌面"];
const CTX_DYN: [&str; 4] = ["打开", "卸载", "属性", "刷新桌面"];
const CTX_DYN_APK: [&str; 5] = ["打开", "权限管理", "卸载", "属性", "刷新桌面"];
const CTX_DYN_INSTALL: [&str; 3] = ["打开", "属性", "刷新桌面"];

// 该桌面图标是否为安卓应用（决定右键菜单是否带「权限管理」）
fn icon_is_apk(dyns: &[DynIcon], icon: i32) -> bool {
    if icon >= ICONS.len() as i32 {
        if let Some(d) = dyns.get((icon - ICONS.len() as i32) as usize) {
            return d.icon == "apk";
        }
    }
    false
}

// 该桌面图标是否为系统安装器快捷方式（不显示「卸载」）
fn icon_is_install(dyns: &[DynIcon], icon: i32) -> bool {
    if icon >= ICONS.len() as i32 {
        if let Some(d) = dyns.get((icon - ICONS.len() as i32) as usize) {
            return d.icon == "install";
        }
    }
    false
}

fn ctx_rows(dyns: &[DynIcon], icon: i32) -> &'static [&'static str] {
    if icon >= ICONS.len() as i32 {
        if icon_is_install(dyns, icon) {
            &CTX_DYN_INSTALL
        } else if icon_is_apk(dyns, icon) {
            &CTX_DYN_APK
        } else {
            &CTX_DYN
        }
    } else if icon >= 0 {
        &CTX_ICON
    } else {
        &CTX_DESKTOP
    }
}

fn ctx_h(dyns: &[DynIcon], icon: i32) -> i32 {
    CTX_PAD * 2 + ctx_rows(dyns, icon).len() as i32 * CTX_ROW
}

fn hit_menu_ctx(dyns: &[DynIcon], icon: i32, x: f64, y: f64) -> i32 {
    let n = ctx_rows(dyns, icon).len() as i32;
    for i in 0..n {
        let y0 = CTX_PAD as f64 + i as f64 * CTX_ROW as f64;
        if x >= 8.0 && x <= CTX_W as f64 - 8.0 && y >= y0 && y <= y0 + CTX_ROW as f64 {
            return i;
        }
    }
    -1
}

unsafe fn draw_menu_ctx(cr: *mut c_void, w: f64, h: f64, sc: &Scene, icon: i32, dyns: &[DynIcon]) {
    let r = 18.0;
    fill_rrect(cr, 0.0, 5.0, w, h - 7.0, r, hx(0x7A4A62, 0.16));
    fill_rrect(cr, 0.0, 0.0, w, h - 4.0, r, hx(0xFFFBFD, 0.985));
    stroke_rrect(cr, 0.5, 0.5, w - 1.0, h - 5.0, r, hx(0xF6D3E2, 0.95), 1.0);
    let rows = ctx_rows(dyns, icon);
    for (i, label) in rows.iter().enumerate() {
        let y = CTX_PAD as f64 + i as f64 * CTX_ROW as f64;
        if sc.hover_menu == i as i32 {
            fill_rrect(cr, 10.0, y + 2.0, w - 20.0, CTX_ROW as f64 - 4.0, 13.0, hx(0xFFE7F0, 1.0));
        }
        let dot = match *label {
            "更换壁纸" => 0xFF94BE,
            "打开终端" => 0x6C6478,
            "打开文件管理器" => 0xFFC35C,
            "系统设置" => 0xB39CFF,
            "刷新桌面" => 0x86C5FF,
            "打开" => 0xFF94BE,
            "权限管理" => 0x62C9A2,
            "卸载" => 0xFF7A9B,
            _ => 0x7FD3BD,
        };
        fill_circle(cr, 30.0, y + CTX_ROW as f64 / 2.0 - 1.0, 5.5, hx(dot, 0.95));
        text_l(cr, label, 46.0, y + CTX_ROW as f64 / 2.0 - 1.0, F_BOLD, hx(INK, 0.98));
    }
}

struct App {
    wl: Wl,
    desktop: LS,
    panel: LS,
    menu: Option<LS>,
    menu_kind: MenuKind,
    focus: Option<u32>,
    px: f64,
    py: f64,
    hover_icon: i32,
    hover_panel: i32,
    hover_menu: i32,
    wp: i32,
    wkey: (i32, i32, i32, i32, i32, i32),
    wp_file_sig: Option<(u64, i64)>,
    dyns: Vec<DynIcon>,
    dyn_sig: Option<(usize, i64)>,
    alive: bool,
}

fn wp_file() -> PathBuf {
    let home = std::env::var("HOME").unwrap_or_else(|_| "/root".to_string());
    PathBuf::from(home).join(".config/qianyu/wallpaper")
}

fn read_wp() -> i32 {
    fs::read_to_string(wp_file()).ok().and_then(|s| s.trim().parse::<i32>().ok()).unwrap_or(0).rem_euclid(3)
}

fn wp_file_sig() -> Option<(u64, i64)> {
    let md = fs::metadata(wp_file()).ok()?;
    let mtime = md.modified().ok()?.duration_since(std::time::UNIX_EPOCH).ok()?.as_nanos() as i64;
    Some((md.len(), mtime))
}

fn log_app(msg: &str) {
    use std::io::Write as _;
    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open("/var/log/qianyu/app.log") {
        let _ = writeln!(f, "[{}] {}", now_text(), msg);
    }
}

fn now_text() -> String {
    let mut t: i64 = 0;
    let mut tm: Tm = unsafe { std::mem::zeroed() };
    unsafe {
        time(&mut t);
        localtime_r(&t, &mut tm);
    }
    format!("{:04}-{:02}-{:02} {:02}:{:02}:{:02}", tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday, tm.tm_hour, tm.tm_min, tm.tm_sec)
}

fn launch(cmd: &str) {
    log_app(&format!("启动: {}", cmd));
    let full = format!("{} >> /var/log/qianyu/app.log 2>&1 &", cmd);
    // 使用 /bin/sh 作为启动器，丢失的控制台/标准输入输出全部重定向，子进程独立运行
    let _ = Command::new("/bin/sh").arg("-c").arg(full).stdin(std::process::Stdio::null()).spawn();
}

fn act_cmd(a: Act) -> Option<&'static str> {
    match a {
        Act::Browser => Some("qianyu-browser"),
        Act::Files => Some("qianyu-files"),
        Act::Terminal => Some("qianyu-terminal"),
        Act::Settings => Some("qianyu-settings"),
        Act::Help => Some("qianyu-help-gui"),
        Act::Trash => Some("qianyu-files --trash"),
        Act::Reboot => Some("systemctl reboot"),
        Act::Poweroff => Some("systemctl poweroff"),
        _ => None,
    }
}

impl App {
    fn new(mut wl: Wl) -> Result<App, String> {
        wl.roundtrip();
        let evs = std::mem::take(&mut wl.pending);
        for e in evs {
            match e {
                Ev::Global(iface, name, ver) => wl.registry_bind(name, &iface, ver),
                Ev::Error(msg) => return Err(format!("Wayland 显示服务报错（初始化）: {}", msg)),
                other => log_app(&format!("初始化事件: {:?}", other)),
            }
        }
        if wl.compositor == 0 || wl.shm == 0 || wl.layer_shell == 0 {
            return Err("Wayland 合成器缺少 wl_compositor / wl_shm / wlr-layer-shell 能力".to_string());
        }
        wl.roundtrip();
        // seat 能力事件
        let evs = std::mem::take(&mut wl.pending);
        for e in evs {
            match e {
                Ev::Caps(c) => {
                    if c & 1 != 0 && wl.pointer == 0 {
                        wl.get_pointer();
                    }
                }
                Ev::Global(iface, name, ver) => wl.registry_bind(name, &iface, ver),
                Ev::Error(msg) => return Err(format!("Wayland 显示服务报错（绑定接口）: {}", msg)),
                other => log_app(&format!("初始化事件2: {:?}", other)),
            }
        }
        if wl.pointer == 0 && wl.seat != 0 {
            wl.get_pointer();
        }
        wl.roundtrip();
        // 锚点：top=1 bottom=2 left=4 right=8；图层：background=0 top=2 overlay=3
        let desktop = LS::create(&mut wl, 0, 1 | 2 | 4 | 8, 0, 0, -1, (0, 0, 0, 0), "qianyu-wallpaper", InputMode::Full);
        let panel = LS::create(&mut wl, 2, 1 | 4 | 8, 0, PANEL_H, PANEL_H + 10, (10, 12, 0, 12), "qianyu-panel", InputMode::Full);
        wl.roundtrip();
        // 第三轮 roundtrip 期间的错误事件直接带出（否则后续请求全部 BrokenPipe）
        if let Some(pos) = wl.pending.iter().position(|e| matches!(e, Ev::Error(_))) {
            if let Ev::Error(msg) = &wl.pending[pos] {
                return Err(format!("Wayland 显示服务报错（创建图层）: {}", msg));
            }
        }
        // 不对 pending 做 clear：桌面/面板的首次 configure 事件要留给主循环处理

        let wp = read_wp();
        let now = now_fields();
        Ok(App {
            wl,
            desktop,
            panel,
            menu: None,
            menu_kind: MenuKind::Start,
            focus: None,
            px: 0.0,
            py: 0.0,
            hover_icon: -1,
            hover_panel: -1,
            hover_menu: -1,
            wp,
            wkey: now,
            wp_file_sig: wp_file_sig(),
            dyns: load_dyns(),
            dyn_sig: dyn_sig(),
            alive: true,
        })
    }

    fn scene(&self) -> Scene {
        let (year, mon, mday, hour, min, wday) = self.wkey;
        Scene {
            hover_icon: self.hover_icon,
            hover_panel: self.hover_panel,
            hover_menu: self.hover_menu,
            wp: self.wp,
            year,
            mon,
            mday,
            hour,
            min,
            wday,
        }
    }

    fn close_menu(&mut self) {
        if let Some(mut ls) = self.menu.take() {
            ls.destroy(&mut self.wl);
            // 保留在 self.menu 里继续接收 release 事件
            self.menu = Some(ls);
            self.menu_kind = MenuKind::Start;
            // 用一个“墓碑”列表不合适——改为直接放进 menu，但 alive=false 不会再渲染
            // 下一次 open 时替换
        }
        self.hover_menu = -1;
    }

    fn open_menu(&mut self, kind: MenuKind) {
        // 清掉旧菜单（含已销毁的墓碑）
        if let Some(mut old) = self.menu.take() {
            if old.alive {
                old.destroy(&mut self.wl);
            }
            if old.buffers.iter().all(|b| !b.busy) {
                for b in old.buffers.drain(..) {
                    free_buffer(&mut self.wl, &b);
                }
            } else {
                // 仍有在途缓冲：丢弃缓冲记录，交由合成器释放（不阻塞）
                for b in old.buffers.drain(..) {
                    unsafe {
                        munmap(b.ptr as *mut c_void, b.size);
                    }
                }
            }
        }
        let (w, h, anchor, margins, ns) = match kind {
            MenuKind::Start => (MENU_W, MENU_H, 1 | 4, (74, 0, 0, 26), "qianyu-menu"),
            MenuKind::Power => (PWR_W, PWR_H, 1 | 8, (74, 24, 0, 0), "qianyu-power"),
            MenuKind::Ctx { x, y, icon } => {
                let h = ctx_h(&self.dyns, icon);
                let sw = if self.desktop.w > 0 { self.desktop.w } else { 1280 };
                let sh = if self.desktop.h > 0 { self.desktop.h } else { 800 };
                let cx = x.clamp(8, (sw - CTX_W - 8).max(8));
                let cy = y.clamp(8, (sh - h - 8).max(8));
                (CTX_W, h, 1 | 4, (cy, 0, 0, cx), "qianyu-ctxmenu")
            }
        };
        let ls = LS::create(&mut self.wl, 3, anchor, w, h, 0, margins, ns, InputMode::Full);
        self.menu = Some(ls);
        self.menu_kind = kind;
        self.hover_menu = -1;
    }

    fn next_wallpaper(&mut self) {
        let n = (self.wp + 1).rem_euclid(3);
        self.wp = n;
        let p = wp_file();
        if let Some(dir) = p.parent() {
            let _ = fs::create_dir_all(dir);
        }
        let _ = fs::write(&p, format!("{}\n", n));
        self.wp_file_sig = wp_file_sig();
        self.desktop.dirty = true;
        log_app(&format!("切换壁纸: {}", n));
    }

    fn mark_hover_changed(&mut self) {
        let (old_i, old_p, old_m) = (self.hover_icon, self.hover_panel, self.hover_menu);
        let mut ni = -1;
        let mut np = -1;
        let mut nm = -1;
        if let Some(f) = self.focus {
            if f == self.desktop.wl_surface {
                ni = hit_icon_n(self.px, self.py, ICONS.len() + self.dyns.len()).map(|v| v as i32).unwrap_or(-1);
            } else if f == self.panel.wl_surface {
                np = hit_panel(self.panel.w as f64, self.px, self.py).unwrap_or(-1);
            } else if let Some(m) = self.menu.as_ref() {
                if m.alive && f == m.wl_surface {
                    let w = m.w as f64;
                    nm = match self.menu_kind {
                        MenuKind::Start => {
                            let mut r = -1;
                            for i in 0..MENU_ITEMS.len() {
                                let yy = 84.0 + i as f64 * 54.0;
                                if self.px >= 12.0 && self.px <= w - 12.0 && self.py >= yy + 3.0 && self.py <= yy + 51.0 {
                                    r = i as i32;
                                }
                            }
                            r
                        }
                        MenuKind::Power => {
                            if self.py >= 16.0 && self.py <= 64.0 {
                                0
                            } else if self.py >= 68.0 && self.py <= 116.0 {
                                1
                            } else {
                                -1
                            }
                        }
                        MenuKind::Ctx { icon, .. } => hit_menu_ctx(&self.dyns, icon, self.px, self.py),
                    };
                }
            }
        }
        if (ni, np, nm) != (old_i, old_p, old_m) {
            self.hover_icon = ni;
            self.hover_panel = np;
            self.hover_menu = nm;
            self.desktop.dirty = true;
            self.panel.dirty = true;
            if let Some(m) = self.menu.as_mut() {
                if m.alive {
                    m.dirty = true;
                }
            }
        }
    }

    fn click(&mut self) {
        let focus = match self.focus {
            Some(f) => f,
            None => return,
        };
        if focus == self.desktop.wl_surface {
            if let Some(i) = hit_icon_n(self.px, self.py, ICONS.len() + self.dyns.len()) {
                if i < ICONS.len() {
                    launch(ICONS[i].cmd);
                } else {
                    let cmd = self.dyns[i - ICONS.len()].cmd.clone();
                    launch(&cmd);
                }
            }
        } else if focus == self.panel.wl_surface {
            match hit_panel(self.panel.w as f64, self.px, self.py) {
                Some(0) => {
                    if self.menu.is_some() && self.menu_kind == MenuKind::Start && self.menu.as_ref().map(|m| m.alive).unwrap_or(false) {
                        self.close_menu();
                    } else {
                        self.open_menu(MenuKind::Start);
                    }
                }
                Some(1) => launch("qianyu-browser"),
                Some(2) => launch("qianyu-files"),
                Some(3) => launch("qianyu-terminal"),
                Some(4) => {
                    if self.menu.is_some() && self.menu_kind == MenuKind::Power && self.menu.as_ref().map(|m| m.alive).unwrap_or(false) {
                        self.close_menu();
                    } else {
                        self.open_menu(MenuKind::Power);
                    }
                }
                _ => {}
            }
        } else if let Some(m) = self.menu.as_ref() {
            if m.alive && focus == m.wl_surface {
                if let MenuKind::Ctx { icon, .. } = self.menu_kind {
                    let idx = hit_menu_ctx(&self.dyns, icon, self.px, self.py);
                    self.close_menu();
                    self.ctx_action(icon, idx);
                    return;
                }
                let w = m.w as f64;
                let act = match self.menu_kind {
                    MenuKind::Start => hit_menu_start(w, self.px, self.py),
                    MenuKind::Power => hit_menu_power(w, self.px, self.py),
                    MenuKind::Ctx { .. } => Act::None,
                };
                self.close_menu();
                if act == Act::Wallpaper {
                    self.next_wallpaper();
                } else if let Some(cmd) = act_cmd(act) {
                    launch(cmd);
                }
            }
        }
    }

    fn right_click(&mut self) {
        let focus = match self.focus {
            Some(f) => f,
            None => return,
        };
        if focus == self.desktop.wl_surface {
            let icon = hit_icon_n(self.px, self.py, ICONS.len() + self.dyns.len()).map(|v| v as i32).unwrap_or(-1);
            self.open_menu(MenuKind::Ctx { x: self.px as i32, y: self.py as i32, icon });
        } else if self.menu.as_ref().map(|m| m.alive && m.wl_surface == focus).unwrap_or(false) {
            self.close_menu();
        }
    }

    fn ctx_action(&mut self, icon: i32, idx: i32) {
        if idx < 0 {
            return;
        }
        if icon >= ICONS.len() as i32 {
            // 动态桌面快捷方式（安装的应用）
            let j = (icon - ICONS.len() as i32) as usize;
            let Some(d) = self.dyns.get(j).cloned() else { return };
            if d.icon == "install" {
                // 安装器快捷方式：打开 / 属性 / 刷新（无卸载）
                match idx {
                    0 => launch(&d.cmd),
                    1 => {
                        let msg = format!(
                            "名称：{}\\n标识：{}\\n启动命令：{}\\n归属：qianyu {} 系统安装器\\n公司：蒙阴乾羽网络科技有限公司",
                            d.name, d.slug, d.cmd, VERSION
                        );
                        launch(&format!("qianyu-notice \"属性 - {}\" \"{}\" info", d.name, msg));
                    }
                    2 => {
                        self.dyns = load_dyns();
                        self.dyn_sig = dyn_sig();
                        self.desktop.dirty = true;
                    }
                    _ => {}
                }
                return;
            }
            if d.icon == "apk" {
                // 安卓应用：打开 / 权限管理 / 卸载 / 属性 / 刷新
                match idx {
                    0 => launch(&d.cmd),
                    1 => launch(&format!("/usr/bin/qianyu-apk --permissions {} >> /var/log/qianyu/android.log 2>&1", d.slug)),
                    2 => {
                        let un = if d.uninst.is_empty() {
                            format!("rm -f \"{}/{}.conf\"", dyn_dir().to_string_lossy(), d.slug)
                        } else {
                            d.uninst.clone()
                        };
                        launch(&un);
                        let _ = fs::remove_file(dyn_dir().join(format!("{}.conf", d.slug)));
                        self.dyns = load_dyns();
                        self.dyn_sig = dyn_sig();
                        self.desktop.dirty = true;
                        launch(&format!("qianyu-notice \"已卸载\" \"已卸载应用：{}\\n应用与桌面快捷方式已一并清理。\" \"files\"", d.name));
                    }
                    3 => {
                        let msg = format!(
                            "名称：{}\\n标识：{}\\n启动命令：{}\\n卸载命令：{}\\n归属：qianyu {} 已安装安卓应用快捷方式\\n公司：蒙阴乾羽网络科技有限公司",
                            d.name, d.slug, d.cmd, if d.uninst.is_empty() { "（无）" } else { &d.uninst }, VERSION
                        );
                        launch(&format!("qianyu-notice \"属性 - {}\" \"{}\" info", d.name, msg));
                    }
                    4 => {
                        self.dyns = load_dyns();
                        self.dyn_sig = dyn_sig();
                        self.desktop.dirty = true;
                    }
                    _ => {}
                }
                return;
            }
            // 其他动态快捷方式（如 Windows 程序）：打开 / 卸载 / 属性 / 刷新
            match idx {
                0 => launch(&d.cmd),
                1 => {
                    let un = if d.uninst.is_empty() {
                        format!("rm -f \"{}/{}.conf\"", dyn_dir().to_string_lossy(), d.slug)
                    } else {
                        d.uninst.clone()
                    };
                    launch(&un);
                    // 立即从桌面移除该快捷方式并刷新
                    let _ = fs::remove_file(dyn_dir().join(format!("{}.conf", d.slug)));
                    self.dyns = load_dyns();
                    self.dyn_sig = dyn_sig();
                    self.desktop.dirty = true;
                    launch(&format!("qianyu-notice \"已卸载\" \"已卸载应用：{}\\n应用文件与桌面快捷方式已一并清理。\" \"files\"", d.name));
                }
                2 => {
                    let msg = format!(
                        "名称：{}\\n标识：{}\\n启动命令：{}\\n卸载命令：{}\\n归属：qianyu {} 已安装应用快捷方式\\n公司：蒙阴乾羽网络科技有限公司",
                        d.name, d.slug, d.cmd, if d.uninst.is_empty() { "（无）" } else { &d.uninst }, VERSION
                    );
                    launch(&format!("qianyu-notice \"属性 - {}\" \"{}\" info", d.name, msg));
                }
                3 => {
                    self.dyns = load_dyns();
                    self.dyn_sig = dyn_sig();
                    self.desktop.dirty = true;
                }
                _ => {}
            }
            return;
        }
        if icon >= 0 {
            let i = icon as usize;
            match idx {
                0 => launch(ICONS[i].cmd),
                1 => {
                    let msg = format!(
                        "名称：{}\\n命令：{}\\n归属：qianyu {} 内置桌面快捷方式\\n公司：蒙阴乾羽网络科技有限公司",
                        ICONS[i].label, ICONS[i].cmd, VERSION
                    );
                    launch(&format!("qianyu-notice \"属性 - {}\" \"{}\" info", ICONS[i].label, msg));
                }
                2 => {
                    self.desktop.dirty = true;
                }
                _ => {}
            }
        } else {
            match idx {
                0 => self.next_wallpaper(),
                1 => launch("qianyu-terminal"),
                2 => launch("qianyu-files"),
                3 => launch("qianyu-settings"),
                4 => {
                    self.desktop.dirty = true;
                }
                _ => {}
            }
        }
    }

    fn handle(&mut self, ev: Ev) {
        match ev {
            Ev::Global(iface, name, ver) => self.wl.registry_bind(name, &iface, ver),
            Ev::Ping(obj, serial) => {
                if obj == self.wl.wm_base {
                    self.wl.wm_pong(serial);
                }
            }
            Ev::CallbackDone(id) => {
                let target = FIRST_FRAME_CB.load(Ordering::Relaxed);
                if target != 0 && id == target {
                    let _ = fs::write("/run/qianyu-desktop-ready", "1\n");
                    log_app("桌面首帧已显示");
                    self.wl.objs.remove(&id);
                }
            }
            Ev::Caps(c) => {
                if c & 1 != 0 && self.wl.pointer == 0 {
                    self.wl.get_pointer();
                }
            }
            Ev::Configure { obj, serial, w, h } => {
                let is_d = self.desktop.alive && self.desktop.layer == obj;
                let is_p = self.panel.alive && self.panel.layer == obj;
                let is_m = self.menu.as_ref().map(|m| m.alive && m.layer == obj).unwrap_or(false);
                if is_d || is_p || is_m {
                    self.wl.ls_ack(obj, serial);
                    log_app(&format!("configure 图层对象={} 尺寸={}x{}", obj, w, h));
                }
                let (nw, nh) = (if w > 0 { w as i32 } else { 0 }, if h > 0 { h as i32 } else { 0 });
                let mut apply = |ls: &mut LS| {
                    let nw = if nw > 0 { nw } else { ls.want_w };
                    let nh = if nh > 0 { nh } else { ls.want_h };
                    if nw != ls.w || nh != ls.h || !ls.configured {
                        ls.w = nw;
                        ls.h = nh;
                        for b in ls.buffers.iter_mut() {
                            if b.w != nw || b.h != nh {
                                b.pending_destroy = true;
                            }
                        }
                        ls.input_dirty = true;
                    }
                    ls.configured = true;
                    ls.dirty = true;
                };
                if is_d {
                    apply(&mut self.desktop);
                } else if is_p {
                    apply(&mut self.panel);
                } else if is_m {
                    if let Some(m) = self.menu.as_mut() {
                        apply(m);
                    }
                }
            }
            Ev::Closed(obj) => {
                let is_menu = self.menu.as_ref().map(|m| m.alive && m.layer == obj).unwrap_or(false);
                if is_menu {
                    self.close_menu();
                } else if obj == self.desktop.layer || obj == self.panel.layer {
                    self.alive = false;
                }
            }
            Ev::Release(id) => {
                self.desktop.release(&mut self.wl, id);
                self.panel.release(&mut self.wl, id);
                if let Some(m) = self.menu.as_mut() {
                    m.release(&mut self.wl, id);
                    // 若菜单已销毁且缓冲都空闲，就彻底清理
                    if !m.alive && m.buffers.iter().all(|b| !b.busy) {
                        for b in m.buffers.drain(..) {
                            free_buffer(&mut self.wl, &b);
                        }
                        self.menu = None;
                    }
                }
            }
            Ev::Enter { surface, x, y } => {
                self.focus = Some(surface);
                self.px = x;
                self.py = y;
                self.mark_hover_changed();
            }
            Ev::Leave { surface } => {
                if self.focus == Some(surface) {
                    self.focus = None;
                    if self.menu.as_ref().map(|m| m.alive && m.wl_surface == surface).unwrap_or(false) {
                        self.close_menu();
                    }
                    self.mark_hover_changed();
                }
            }
            Ev::Motion { x, y } => {
                self.px = x;
                self.py = y;
                self.mark_hover_changed();
            }
            Ev::Button { button, state } => {
                if state == 1 {
                    if button == 0x110 {
                        self.click();
                    } else if button == 0x111 {
                        self.right_click();
                    }
                }
            }
            Ev::Error(msg) => {
                log_app(&format!("Wayland 协议错误: {}", msg));
                self.alive = false;
            }
        }
    }

    fn tick(&mut self) {
        let now = now_fields();
        if now != self.wkey {
            self.wkey = now;
            self.panel.dirty = true;
        }
        let sig = wp_file_sig();
        if sig != self.wp_file_sig {
            self.wp_file_sig = sig;
            let n = read_wp();
            if n != self.wp {
                self.wp = n;
                self.desktop.dirty = true;
            }
        }
        // 动态桌面快捷方式目录变化时自动刷新
        let dsig = dyn_sig();
        if dsig != self.dyn_sig {
            self.dyn_sig = dsig;
            self.dyns = load_dyns();
            self.desktop.dirty = true;
            log_app(&format!("动态桌面快捷方式刷新：{} 个", self.dyns.len()));
        }
        // 面板上的「中文」只是静态指示；若 fcitx5 存在则无需额外处理
    }

    fn render(&mut self) {
        let sc = self.scene();
        let App { wl, desktop, panel, menu, menu_kind, dyns, .. } = self;
        render_ls(wl, desktop, Kind::Desktop, &sc, dyns);
        render_ls(wl, panel, Kind::Panel, &sc, dyns);
        if let Some(m) = menu.as_mut() {
            if m.alive {
                let k = match *menu_kind {
                    MenuKind::Start => Kind::MenuStart,
                    MenuKind::Power => Kind::MenuPower,
                    MenuKind::Ctx { icon, .. } => Kind::MenuCtx(icon),
                };
                render_ls(wl, m, k, &sc, dyns);
            }
        }
    }
}

// ───────────────────────────── 预览渲染（--preview 目录） ─────────────────────────────

fn preview(dir: &str) -> i32 {
    let _ = fs::create_dir_all(dir);
    let (year, mon, mday, hour, min, wday) = now_fields();
    let base = Scene { hover_icon: -1, hover_panel: -1, hover_menu: -1, wp: 0, year, mon, mday, hour, min, wday };
    let (w, h) = (1280i32, 760i32);
    let cases: Vec<(&str, Scene, bool, i32)> = vec![
        ("desktop-0.png", Scene { wp: 0, ..base }, false, -2),
        ("desktop-1.png", Scene { wp: 1, ..base }, false, -2),
        ("desktop-2.png", Scene { wp: 2, ..base }, false, -2),
        ("menu.png", Scene { wp: 0, hover_icon: 1, hover_panel: 0, hover_menu: 2, ..base }, true, -2),
        ("ctx-desktop.png", Scene { wp: 1, ..base }, false, -1),
        ("ctx-icon.png", Scene { wp: 2, ..base }, false, 1),
        ("ctx-dyn.png", Scene { wp: 0, ..base }, false, 4),
        ("ctx-apk.png", Scene { wp: 2, ..base }, false, 5),
    ];
    let sample_dyns: Vec<DynIcon> = vec![
        DynIcon { slug: "demo-exe".into(), name: "示例软件".into(), cmd: "qianyu-exe --launch demo-exe".into(), uninst: "qianyu-exe --uninstall demo-exe".into(), icon: "exe".into() },
        DynIcon { slug: "demo-apk".into(), name: "安卓应用".into(), cmd: "qianyu-apk --launch demo-apk".into(), uninst: "qianyu-apk --uninstall demo-apk".into(), icon: "apk".into() },
    ];
    for (name, sc, menu_open, ctx) in cases {
        unsafe {
            let surf = cairo_image_surface_create(0, w, h);
            let cr = cairo_create(surf);
            cairo_set_line_cap(cr, 1);
            cairo_set_line_join(cr, 1);
            draw_wallpaper(cr, w as f64, h as f64, sc.wp);
            draw_desktop_icons(cr, &sc, &sample_dyns);
            cairo_save(cr);
            cairo_translate(cr, 12.0, 10.0);
            draw_panel(cr, (w - 24) as f64, PANEL_H as f64, &sc);
            cairo_restore(cr);
            if menu_open {
                cairo_save(cr);
                cairo_translate(cr, 26.0, 74.0);
                draw_menu_start(cr, MENU_W as f64, MENU_H as f64, &sc);
                cairo_restore(cr);
                cairo_save(cr);
                cairo_translate(cr, (w - 24 - PWR_W) as f64, 74.0);
                draw_menu_power(cr, PWR_W as f64, PWR_H as f64, &Scene { hover_menu: 0, ..sc });
                cairo_restore(cr);
            }
            if ctx >= -1 {
                cairo_save(cr);
                cairo_translate(cr, 430.0, 190.0);
                draw_menu_ctx(cr, CTX_W as f64, ctx_h(&sample_dyns, ctx) as f64, &Scene { hover_menu: 1, ..sc }, ctx, &sample_dyns);
                cairo_restore(cr);
            }
            cairo_surface_flush(surf);
            let p = CString::new(format!("{}/{}", dir, name)).unwrap();
            cairo_surface_write_to_png(surf, p.as_ptr());
            cairo_destroy(cr);
            cairo_surface_destroy(surf);
        }
    }
    println!("预览已生成到 {}（{}）", dir, wallpaper_names().join(" / "));
    0
}

// ───────────────────────────── 主入口 ─────────────────────────────

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() >= 3 && args[1] == "--preview" {
        std::process::exit(preview(&args[2]));
    }
    if args.len() >= 2 && (args[1] == "--version" || args[1] == "-v") {
        println!("qianyu-desktop {}", VERSION);
        return;
    }
    let wl = match Wl::connect() {
        Ok(w) => w,
        Err(e) => {
            eprintln!("qianyu-desktop: 无法启动桌面壳：{}", e);
            std::process::exit(1);
        }
    };
    let mut app = match App::new(wl) {
        Ok(a) => a,
        Err(e) => {
            eprintln!("qianyu-desktop: {}", e);
            std::process::exit(2);
        }
    };
    log_app("qianyu-desktop 启动");
    if std::env::var("QIANYU_DEMO_MENU").ok().as_deref() == Some("1") {
        app.open_menu(MenuKind::Start);
    }
    // 调试用：QIANYU_DEMO_CTX=1 展开桌面空白处右键菜单；=icon 展开图标右键菜单（默认不设置）
    match std::env::var("QIANYU_DEMO_CTX").ok().as_deref() {
        Some("1") => app.open_menu(MenuKind::Ctx { x: 430, y: 250, icon: -1 }),
        Some("icon") => app.open_menu(MenuKind::Ctx { x: 40, y: 130, icon: 1 }),
        _ => {}
    }
    while app.alive {
        app.wl.read_some(120);
        let evs = std::mem::take(&mut app.wl.pending);
        for e in evs {
            app.handle(e);
        }
        if !app.alive {
            break;
        }
        app.tick();
        app.render();
    }
    log_app("qianyu-desktop 退出");
}