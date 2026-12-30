// qianyu-ui — qianyu OS 1.0.0 自研界面基础库
// 纯 Rust、零第三方 crate：手写 Wayland 线协议（xdg-shell 窗口 + wl_seat 指针/键盘 + xkbcommon 键盘解码），
// 通过 FFI 调用系统自带的 cairo / pango 绘制矢量界面与中文排版。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

#![allow(dead_code)]

use std::collections::VecDeque;
use std::ffi::{c_char, c_int, c_void, CString};
use std::fs::File;
use std::io::{Read, Write};
use std::os::unix::io::{AsRawFd, FromRawFd, RawFd};
use std::os::unix::net::UnixStream;
use std::ptr::{null, null_mut};

pub const VERSION: &str = "1.0.0";
const FRAC_PI_2: f64 = std::f64::consts::FRAC_PI_2;
const PI: f64 = std::f64::consts::PI;
const TAU: f64 = std::f64::consts::TAU;

// ───────────────────────────── 系统 FFI ─────────────────────────────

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

extern "C" {
    fn memfd_create(name: *const c_char, flags: u32) -> c_int;
    fn ftruncate(fd: c_int, len: i64) -> c_int;
    fn mmap(addr: *mut c_void, len: usize, prot: c_int, flags: c_int, fd: c_int, off: i64) -> *mut c_void;
    fn munmap(addr: *mut c_void, len: usize) -> c_int;
    fn close(fd: c_int) -> c_int;
    fn sendmsg(fd: c_int, msg: *const MsgHdr, flags: c_int) -> isize;
    fn recvmsg(fd: c_int, msg: *mut MsgHdr, flags: c_int) -> isize;
    fn poll(fds: *mut PollFd, nfds: u64, timeout: c_int) -> c_int;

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
    fn cairo_stroke(cr: *mut c_void);
    fn cairo_paint(cr: *mut c_void);
    fn cairo_save(cr: *mut c_void);
    fn cairo_restore(cr: *mut c_void);
    fn cairo_translate(cr: *mut c_void, x: f64, y: f64);
    fn cairo_scale(cr: *mut c_void, sx: f64, sy: f64);
    fn cairo_rotate(cr: *mut c_void, a: f64);
    fn cairo_pattern_create_linear(x0: f64, y0: f64, x1: f64, y1: f64) -> *mut c_void;
    fn cairo_pattern_add_color_stop_rgba(pat: *mut c_void, offset: f64, r: f64, g: f64, b: f64, a: f64);
    fn cairo_set_source(cr: *mut c_void, pat: *mut c_void);
    fn cairo_pattern_destroy(pat: *mut c_void);
    fn cairo_clip(cr: *mut c_void);

    fn pango_cairo_create_layout(cr: *mut c_void) -> *mut c_void;
    fn pango_cairo_show_layout(cr: *mut c_void, layout: *mut c_void);
    fn pango_font_description_from_string(s: *const c_char) -> *mut c_void;
    fn pango_font_description_free(d: *mut c_void);
    fn pango_layout_set_font_description(layout: *mut c_void, d: *mut c_void);
    fn pango_layout_set_text(layout: *mut c_void, s: *const c_char, len: c_int);
    fn pango_layout_get_pixel_size(layout: *mut c_void, w: *mut c_int, h: *mut c_int);
    fn g_object_unref(obj: *mut c_void);

    fn xkb_context_new(flags: u32) -> *mut c_void;
    fn xkb_keymap_new_from_string(ctx: *mut c_void, s: *const c_char, fmt: u32, flags: u32) -> *mut c_void;
    fn xkb_keymap_new_from_names(ctx: *mut c_void, names: *const c_void, flags: u32) -> *mut c_void;
    fn xkb_state_new(keymap: *mut c_void) -> *mut c_void;
    fn xkb_state_update_mask(st: *mut c_void, dep: u32, lat: u32, lock: u32, d0: u32, d1: u32, d2: u32, g: u32) -> u32;
    fn xkb_state_key_get_one_sym(st: *mut c_void, key: u32) -> u32;
    fn xkb_state_key_get_utf8(st: *mut c_void, key: u32, buf: *mut c_char, len: usize) -> c_int;
    fn xkb_state_mod_name_is_active(st: *mut c_void, name: *const c_char, ty: u32) -> c_int;
}

// ───────────────────────────── 颜色与绘制辅助 ─────────────────────────────

#[derive(Clone, Copy)]
pub struct Col(pub f64, pub f64, pub f64, pub f64);

pub fn hx(v: u32, a: f64) -> Col {
    Col(((v >> 16) & 255) as f64 / 255.0, ((v >> 8) & 255) as f64 / 255.0, (v & 255) as f64 / 255.0, a)
}

pub const INK: u32 = 0x4B3340; // 深葡萄灰（主文字）
pub const INK2: u32 = 0x8D7783; // 次级文字
pub const PINK: u32 = 0xFF94BE;
pub const PINK_SOFT: u32 = 0xFFE3EE;
pub const PINK_LINE: u32 = 0xF3D3E0;
pub const PAPER: u32 = 0xFFFBFD;

pub unsafe fn set_col(cr: *mut c_void, c: Col) {
    cairo_set_source_rgba(cr, c.0, c.1, c.2, c.3);
}

pub unsafe fn rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64) {
    let r = r.min(w / 2.0).min(h / 2.0).max(0.0);
    cairo_new_sub_path(cr);
    cairo_arc(cr, x + w - r, y + r, r, -FRAC_PI_2, 0.0);
    cairo_arc(cr, x + w - r, y + h - r, r, 0.0, FRAC_PI_2);
    cairo_arc(cr, x + r, y + h - r, r, FRAC_PI_2, PI);
    cairo_arc(cr, x + r, y + r, r, PI, 3.0 * FRAC_PI_2);
    cairo_close_path(cr);
}

pub unsafe fn fill_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c: Col) {
    rrect(cr, x, y, w, h, r);
    set_col(cr, c);
    cairo_fill(cr);
}

pub unsafe fn stroke_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c: Col, lw: f64) {
    rrect(cr, x, y, w, h, r);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_stroke(cr);
}

pub unsafe fn grad_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64, c1: u32, c2: u32) {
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

pub unsafe fn fill_circle(cr: *mut c_void, cx: f64, cy: f64, r: f64, c: Col) {
    cairo_new_path(cr);
    cairo_arc(cr, cx, cy, r, 0.0, TAU);
    set_col(cr, c);
    cairo_fill(cr);
}

pub unsafe fn stroke_circle(cr: *mut c_void, cx: f64, cy: f64, r: f64, c: Col, lw: f64) {
    cairo_new_path(cr);
    cairo_arc(cr, cx, cy, r, 0.0, TAU);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_stroke(cr);
}

pub unsafe fn line(cr: *mut c_void, x1: f64, y1: f64, x2: f64, y2: f64, c: Col, lw: f64) {
    cairo_new_path(cr);
    cairo_move_to(cr, x1, y1);
    cairo_line_to(cr, x2, y2);
    set_col(cr, c);
    cairo_set_line_width(cr, lw);
    cairo_set_line_cap(cr, 1);
    cairo_stroke(cr);
}

pub unsafe fn clip_rrect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, r: f64) {
    rrect(cr, x, y, w, h, r);
    cairo_clip(cr);
}

pub unsafe fn clip_rect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64) {
    cairo_new_path(cr);
    cairo_rectangle(cr, x, y, w, h);
    cairo_clip(cr);
}

/// 保存 / 恢复 cairo 绘图状态（裁剪、变换等）
pub unsafe fn save(cr: *mut c_void) {
    cairo_save(cr);
}
pub unsafe fn restore(cr: *mut c_void) {
    cairo_restore(cr);
}

pub unsafe fn fill_rect(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, c: Col) {
    set_col(cr, c);
    cairo_rectangle(cr, x, y, w, h);
    cairo_fill(cr);
}

/// 纯色背景（整窗）
pub unsafe fn fill_bg(cr: *mut c_void, w: i32, h: i32, c: Col) {
    set_col(cr, c);
    cairo_rectangle(cr, 0.0, 0.0, w as f64, h as f64);
    cairo_fill(cr);
}

/// 细滚动条：轨道 + 圆角滑块（用于列表/终端/文档）
pub unsafe fn draw_scrollbar(cr: *mut c_void, x: f64, y: f64, h: f64, frac0: f64, frac1: f64, col: Col) {
    fill_rrect(cr, x, y, 6.0, h, 3.0, hx(0xFFFFFF, 0.06));
    let a = (frac0.clamp(0.0, 1.0) * h).max(0.0);
    let b = (frac1.clamp(0.0, 1.0) * h).min(h);
    if b > a + 8.0 {
        fill_rrect(cr, x, y + a, 6.0, b - a, 3.0, col);
    }
}

// ───────────────────────────── 文字（pango + cairo） ─────────────────────────────

pub unsafe fn text_size(cr: *mut c_void, s: &str, font: &str) -> (i32, i32) {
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

pub unsafe fn text_at(cr: *mut c_void, s: &str, x: f64, y: f64, font: &str, c: Col) {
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

/// 左对齐，垂直居中于 cy，返回宽度
pub unsafe fn text_l(cr: *mut c_void, s: &str, x: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, x, cy - h as f64 / 2.0, font, c);
    w as f64
}

/// 水平居中于 cx，垂直居中于 cy，返回宽度
pub unsafe fn text_c(cr: *mut c_void, s: &str, cx: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, cx - w as f64 / 2.0, cy - h as f64 / 2.0, font, c);
    w as f64
}

/// 右对齐于 right，垂直居中于 cy，返回宽度
pub unsafe fn text_r(cr: *mut c_void, s: &str, right: f64, cy: f64, font: &str, c: Col) -> f64 {
    let (w, h) = text_size(cr, s, font);
    text_at(cr, s, right - w as f64, cy - h as f64 / 2.0, font, c);
    w as f64
}

/// 按最大宽度折行（中文按字、英文按词近似），返回行列表
pub unsafe fn wrap_lines(cr: *mut c_void, s: &str, font: &str, max_w: f64) -> Vec<String> {
    let mut out = Vec::new();
    for para in s.split('\n') {
        if para.is_empty() {
            out.push(String::new());
            continue;
        }
        let mut cur = String::new();
        for ch in para.chars() {
            cur.push(ch);
            let (w, _) = text_size(cr, &cur, font);
            if w as f64 > max_w && cur.chars().count() > 1 {
                cur.pop();
                out.push(std::mem::take(&mut cur));
                cur.push(ch);
            }
        }
        if !cur.is_empty() {
            out.push(cur);
        }
    }
    out
}

/// 在无窗口环境（如 --preview）下创建图像表面并交给回调绘制
pub unsafe fn with_image<F: FnOnce(*mut c_void, i32, i32)>(w: i32, h: i32, f: F) -> *mut c_void {
    let surf = cairo_image_surface_create(0, w, h);
    let cr = cairo_create(surf);
    f(cr, w, h);
    cairo_destroy(cr);
    cairo_surface_flush(surf);
    surf
}

pub unsafe fn write_png(surf: *mut c_void, path: &str) -> i32 {
    let p = CString::new(path).unwrap();
    let r = cairo_surface_write_to_png(surf, p.as_ptr());
    cairo_surface_destroy(surf);
    r
}

/// 量取文字宽高（自建临时表面）
pub fn measure(s: &str, font: &str) -> (i32, i32) {
    unsafe {
        let surf = cairo_image_surface_create(0, 8, 8);
        let cr = cairo_create(surf);
        let r = text_size(cr, s, font);
        cairo_destroy(cr);
        cairo_surface_destroy(surf);
        r
    }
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
    Keyboard,
    WmBase,
    XdgSurface,
    XdgToplevel,
    DecoMgr,
    XdgDecoration,
    Unknown,
}

#[derive(Debug)]
enum Ev {
    Global(String, u32, u32),
    CallbackDone(u32),
    Ping(u32, u32),
    Release(u32),
    Error(String),
    TopConfigure { w: i32, h: i32, maximized: bool, activated: bool },
    XdgConfigure(u32),
    TopClose,
    PointerEnter { surface: u32, x: f64, y: f64 },
    PointerLeave { surface: u32 },
    PointerMotion { x: f64, y: f64 },
    PointerButton { serial: u32, button: u32, state: u32 },
    Axis { v: f64 },
    Keymap(String),
    Key(KeyInput),
}

/// 键盘事件（已由 xkbcommon 解码）
#[derive(Clone, Debug)]
pub struct KeyInput {
    pub keysym: u32,
    pub text: String,
    pub ctrl: bool,
    pub alt: bool,
    pub shift: bool,
}

/// 应用层收到的输入/窗口事件
#[derive(Debug)]
pub enum Input {
    Resize(i32, i32),
    Close,
    Redraw,
    Fd,
    PointerEnter { x: f64, y: f64 },
    PointerLeave,
    PointerMotion { x: f64, y: f64 },
    PointerButton { button: u32, pressed: bool },
    Axis { v: f64 },
    Key(KeyInput),
    Text(String),
}

fn rd_u32(p: &[u8], o: usize) -> u32 {
    u32::from_le_bytes([p[o], p[o + 1], p[o + 2], p[o + 3]])
}
fn rd_i32(p: &[u8], o: usize) -> i32 {
    rd_u32(p, o) as i32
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
    objs: std::collections::HashMap<u32, Obj>,
    rbuf: Vec<u8>,
    rfds: VecDeque<RawFd>,
    pending: Vec<Ev>,
    compositor: u32,
    shm: u32,
    seat: u32,
    pointer: u32,
    keyboard: u32,
    wm_base: u32,
    deco_mgr: u32,
    xkb_ctx: *mut c_void,
    xkb_keymap: *mut c_void,
    xkb_state: *mut c_void,
    mods: (u32, u32, u32, u32),
}

impl Wl {
    fn connect() -> Result<Wl, String> {
        let dir = std::env::var("XDG_RUNTIME_DIR").map_err(|_| "未设置 XDG_RUNTIME_DIR".to_string())?;
        let name = std::env::var("WAYLAND_DISPLAY").unwrap_or_else(|_| "wayland-0".to_string());
        let path = format!("{}/{}", dir, name);
        let stream = UnixStream::connect(&path).map_err(|e| format!("连接 Wayland 显示服务 {} 失败: {}", path, e))?;
        let _ = stream.set_nonblocking(true);
        let mut objs = std::collections::HashMap::new();
        objs.insert(1, Obj::Display);
        objs.insert(2, Obj::Registry);
        // libwayland 服务端要求客户端对象 id 从 1 起连续递增（wl_map_reserve_new），这里从 3 开始分配
        let mut wl = Wl {
            stream,
            next_id: 3,
            objs,
            rbuf: Vec::with_capacity(8192),
            rfds: VecDeque::new(),
            pending: Vec::new(),
            compositor: 0,
            shm: 0,
            seat: 0,
            pointer: 0,
            keyboard: 0,
            wm_base: 0,
            deco_mgr: 0,
            xkb_ctx: null_mut(),
            xkb_keymap: null_mut(),
            xkb_state: null_mut(),
            mods: (0, 0, 0, 0),
        };
        wl.write_msg(1, 1, &2u32.to_le_bytes()); // wl_display.get_registry(new_id=2)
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
            eprintln!("[qianyu-ui] 发送失败 obj={} op={} 错误={:?}", obj, opcode, e.kind());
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
            let _ = sendmsg(self.stream.as_raw_fd(), &msgh, 0);
        }
    }

    fn bind_global(&mut self, name: u32, iface: &str, ver: u32) {
        let (kind, want) = match iface {
            "wl_compositor" => (Obj::Compositor, 4),
            "wl_shm" => (Obj::Shm, 1),
            "wl_seat" => (Obj::Seat, 5),
            "xdg_wm_base" => (Obj::WmBase, 1),
            "zxdg_decoration_manager_v1" => (Obj::DecoMgr, 1),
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
            Obj::Seat => {
                self.seat = id;
                // get_pointer(new_id) / get_keyboard(new_id)
                let p = self.alloc(Obj::Pointer);
                self.pointer = p;
                self.write_msg(id, 0, &p.to_le_bytes());
                let k = self.alloc(Obj::Keyboard);
                self.keyboard = k;
                self.write_msg(id, 1, &k.to_le_bytes());
            }
            Obj::WmBase => self.wm_base = id,
            Obj::DecoMgr => self.deco_mgr = id,
            _ => {}
        }
    }

    fn roundtrip(&mut self) {
        let cb = self.alloc(Obj::Callback);
        self.write_msg(1, 0, &cb.to_le_bytes());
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

    fn create_surface(&mut self) -> u32 {
        let id = self.alloc(Obj::Surface);
        self.write_msg(self.compositor, 0, &id.to_le_bytes());
        id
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
    fn surface_commit(&mut self, s: u32) {
        self.write_msg(s, 6, &[]);
    }
    fn surface_destroy(&mut self, s: u32) {
        self.write_msg(s, 0, &[]);
        self.objs.remove(&s);
    }
    fn set_input_region(&mut self, s: u32, w: i32, h: i32) {
        let r = self.alloc(Obj::Region);
        let mut b = Vec::new();
        for v in [0, 0, w, h] {
            b.extend(v.to_le_bytes());
        }
        self.write_msg(self.compositor, 1, &r.to_le_bytes());
        self.write_msg(r, 1, &b);
        self.write_msg(s, 5, &r.to_le_bytes());
        self.write_msg(r, 0, &[]);
        self.objs.remove(&r);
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
    fn wm_pong(&mut self, serial: u32) {
        self.write_msg(self.wm_base, 3, &serial.to_le_bytes());
    }
    fn xdg_set_title(&mut self, tl: u32, s: &str) {
        let b = strb(s);
        self.write_msg(tl, 2, &b);
    }
    fn xdg_set_app_id(&mut self, tl: u32, s: &str) {
        let b = strb(s);
        self.write_msg(tl, 3, &b);
    }
    fn xdg_set_max_size(&mut self, tl: u32, w: i32, h: i32) {
        let mut b = Vec::new();
        b.extend(w.to_le_bytes());
        b.extend(h.to_le_bytes());
        self.write_msg(tl, 7, &b);
    }
    fn xdg_set_min_size(&mut self, tl: u32, w: i32, h: i32) {
        let mut b = Vec::new();
        b.extend(w.to_le_bytes());
        b.extend(h.to_le_bytes());
        self.write_msg(tl, 8, &b);
    }
    fn xdg_ack(&mut self, xs: u32, serial: u32) {
        self.write_msg(xs, 4, &serial.to_le_bytes());
    }

    fn take_events(&mut self) -> Vec<Ev> {
        std::mem::take(&mut self.pending)
    }

    fn set_keymap(&mut self, s: &str) {
        unsafe {
            if self.xkb_state != null_mut() {
                return;
            }
            if self.xkb_ctx == null_mut() {
                self.xkb_ctx = xkb_context_new(0);
            }
            let cs = match CString::new(s.trim_end_matches('\0')) {
                Ok(c) => c,
                Err(_) => return,
            };
            let km = xkb_keymap_new_from_string(self.xkb_ctx, cs.as_ptr(), 1, 0);
            if km == null_mut() {
                eprintln!("[qianyu-ui] 键盘映射解析失败");
                return;
            }
            self.xkb_keymap = km;
            self.xkb_state = xkb_state_new(km);
        }
    }

    /// 未收到合成器键盘映射时，用 xkbcommon 的系统默认键盘规则兜底建表
    fn ensure_keymap(&mut self) {
        unsafe {
            if self.xkb_state != null_mut() {
                return;
            }
            if self.xkb_ctx == null_mut() {
                self.xkb_ctx = xkb_context_new(0);
            }
            let km = xkb_keymap_new_from_names(self.xkb_ctx, null(), 0);
            if km != null_mut() {
                self.xkb_keymap = km;
                self.xkb_state = xkb_state_new(km);
            }
        }
    }

    fn translate_key(&mut self, key: u32) -> Option<KeyInput> {
        unsafe {
            self.ensure_keymap();
            if self.xkb_state == null_mut() {
                return None;
            }
            xkb_state_update_mask(self.xkb_state, self.mods.0, self.mods.1, self.mods.2, 0, 0, 0, self.mods.3);
            let kc = key + 8;
            let sym = xkb_state_key_get_one_sym(self.xkb_state, kc);
            let mut buf = [0u8; 64];
            let n = xkb_state_key_get_utf8(self.xkb_state, kc, buf.as_mut_ptr() as *mut c_char, 64);
            let mut text = String::new();
            if n > 0 {
                let n = (n as usize).min(63);
                if let Ok(s) = std::str::from_utf8(&buf[..n]) {
                    text = s.to_string();
                }
            }
            let ctrl = xkb_state_mod_name_is_active(self.xkb_state, b"Control\0".as_ptr() as *const c_char, 8) > 0;
            let alt = xkb_state_mod_name_is_active(self.xkb_state, b"Mod1\0".as_ptr() as *const c_char, 8) > 0;
            let shift = xkb_state_mod_name_is_active(self.xkb_state, b"Shift\0".as_ptr() as *const c_char, 8) > 0;
            Some(KeyInput { keysym: sym, text, ctrl, alt, shift })
        }
    }

    fn read_some(&mut self, timeout_ms: i32) {
        let fd = self.stream.as_raw_fd();
        let mut pfd = PollFd { fd, events: 1, revents: 0 };
        let r = unsafe { poll(&mut pfd as *mut PollFd, 1, timeout_ms) };
        if r <= 0 {
            return;
        }
        loop {
            let mut buf = [0u8; 8192];
            let mut cbuf = [0u8; 256];
            let mut iov = IoVec { iov_base: buf.as_mut_ptr() as *mut c_void, iov_len: buf.len() };
            let mut msgh = MsgHdr {
                msg_name: null_mut(),
                msg_namelen: 0,
                msg_iov: &mut iov,
                msg_iovlen: 1,
                msg_control: cbuf.as_mut_ptr() as *mut c_void,
                msg_controllen: cbuf.len(),
                msg_flags: 0,
            };
            let n = unsafe { recvmsg(self.stream.as_raw_fd(), &mut msgh as *mut MsgHdr, 0x40) }; // MSG_DONTWAIT
            if n <= 0 {
                break;
            }
            let n = n as usize;
            // 解析 SCM_RIGHTS 文件描述符（键盘 keymap）
            let mut off = 0usize;
            while off + 16 <= msgh.msg_controllen {
                let clen = usize::from_ne_bytes([cbuf[off], cbuf[off + 1], cbuf[off + 2], cbuf[off + 3], cbuf[off + 4], cbuf[off + 5], cbuf[off + 6], cbuf[off + 7]]);
                let level = i32::from_ne_bytes([cbuf[off + 8], cbuf[off + 9], cbuf[off + 10], cbuf[off + 11]]);
                let typ = i32::from_ne_bytes([cbuf[off + 12], cbuf[off + 13], cbuf[off + 14], cbuf[off + 15]]);
                if clen < 16 || off + clen > msgh.msg_controllen {
                    break;
                }
                if level == 1 && typ == 1 {
                    let mut d = off + 16;
                    while d + 4 <= off + clen {
                        let f = i32::from_ne_bytes([cbuf[d], cbuf[d + 1], cbuf[d + 2], cbuf[d + 3]]);
                        self.rfds.push_back(f);
                        d += 4;
                    }
                }
                off += (clen + 7) & !7;
            }
            self.rbuf.extend_from_slice(&buf[..n]);
            if n < buf.len() {
                break;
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
            if size < 8 || size > 1 << 20 {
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
                Obj::Registry => {
                    if opcode == 0 {
                        let name = rd_u32(&payload, 0);
                        let (iface, o) = rd_str(&payload, 4);
                        let ver = rd_u32(&payload, o);
                        self.pending.push(Ev::Global(iface, name, ver));
                    }
                }
                Obj::Callback => {
                    if opcode == 0 {
                        self.pending.push(Ev::CallbackDone(obj));
                    }
                }
                Obj::WmBase => {
                    if opcode == 0 {
                        self.pending.push(Ev::Ping(obj, rd_u32(&payload, 0)));
                    }
                }
                Obj::XdgSurface => {
                    if opcode == 0 {
                        self.pending.push(Ev::XdgConfigure(rd_u32(&payload, 0)));
                    }
                }
                Obj::XdgToplevel => match opcode {
                    0 => {
                        let w = rd_i32(&payload, 0);
                        let h = rd_i32(&payload, 4);
                        let mut maximized = false;
                        let mut activated = false;
                        if payload.len() >= 12 {
                            let n = rd_u32(&payload, 8) as usize;
                            for i in 0..n {
                                let o = 12 + i * 4;
                                if o + 4 <= payload.len() {
                                    match rd_u32(&payload, o) {
                                        1 => maximized = true,
                                        3 => activated = true,
                                        _ => {}
                                    }
                                }
                            }
                        }
                        self.pending.push(Ev::TopConfigure { w, h, maximized, activated });
                    }
                    1 => self.pending.push(Ev::TopClose),
                    _ => {}
                },
                Obj::Shm => {
                    // wl_shm.format（忽略，已知 ARGB8888）
                }
                Obj::Buffer => {
                    if opcode == 0 {
                        self.pending.push(Ev::Release(obj));
                    }
                }
                Obj::Seat => {}
                Obj::Pointer => match opcode {
                    0 => {
                        let surface = rd_u32(&payload, 4);
                        let x = rd_fixed(&payload, 8);
                        let y = rd_fixed(&payload, 12);
                        self.pending.push(Ev::PointerEnter { surface, x, y });
                    }
                    1 => {
                        let surface = rd_u32(&payload, 4);
                        self.pending.push(Ev::PointerLeave { surface });
                    }
                    2 => {
                        let x = rd_fixed(&payload, 4);
                        let y = rd_fixed(&payload, 8);
                        self.pending.push(Ev::PointerMotion { x, y });
                    }
                    3 => {
                        let serial = rd_u32(&payload, 0);
                        let button = rd_u32(&payload, 8);
                        let state = rd_u32(&payload, 12);
                        self.pending.push(Ev::PointerButton { serial, button, state });
                    }
                    4 => {
                        let v = rd_fixed(&payload, 8);
                        self.pending.push(Ev::Axis { v });
                    }
                    _ => {}
                },
                Obj::Keyboard => match opcode {
                    0 => {
                        if let Some(fd) = self.rfds.pop_front() {
                            let mut f = unsafe { File::from_raw_fd(fd) };
                            let mut s = String::new();
                            let _ = f.read_to_string(&mut s);
                            self.pending.push(Ev::Keymap(s.trim_end_matches('\0').to_string()));
                        }
                    }
                    3 => {
                        let key = rd_u32(&payload, 8);
                        let state = rd_u32(&payload, 12);
                        if state == 1 {
                            if let Some(k) = self.translate_key(key) {
                                self.pending.push(Ev::Key(k));
                            } else {
                                eprintln!("[qianyu-ui] 键盘按键无法解码 key={}（未收到键盘映射）", key);
                            }
                        }
                    }
                    4 => {
                        self.mods = (rd_u32(&payload, 4), rd_u32(&payload, 8), rd_u32(&payload, 12), rd_u32(&payload, 16));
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
        }
    }
}

// ───────────────────────────── 应用窗口（xdg-shell toplevel） ─────────────────────────────

struct WinBuf {
    id: u32,
    ptr: *mut u8,
    size: usize,
    w: i32,
    h: i32,
    busy: bool,
}

fn memfd(size: usize) -> i32 {
    let name = CString::new("qianyu-ui").unwrap();
    unsafe { memfd_create(name.as_ptr(), 1) }
}

fn new_buffer(wl: &mut Wl, w: i32, h: i32) -> Option<WinBuf> {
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
        Some(WinBuf { id, ptr: ptr as *mut u8, size, w, h, busy: false })
    }
}

fn free_buffer(wl: &mut Wl, b: &WinBuf) {
    wl.buffer_destroy(b.id);
    unsafe {
        munmap(b.ptr as *mut c_void, b.size);
    }
}

pub struct Window {
    wl: Wl,
    surface: u32,
    xdg_surface: u32,
    toplevel: u32,
    pub width: i32,
    pub height: i32,
    pub configured: bool,
    pub closed: bool,
    pub focused: bool,
    pub pointer_x: f64,
    pub pointer_y: f64,
    pub pointer_inside: bool,
    pub pointer_down: bool,
    buffers: Vec<WinBuf>,
    pending_size: Option<(i32, i32)>,
    fixed: bool,
    last_title: String,
    titlebar: bool,
    pub titlebar_hover: Option<u8>,
    pub maximized: bool,
    last_btn_serial: u32,
    pub icon: &'static str,
}

impl Window {
    /// 创建 xdg-shell 顶层窗口（无自绘标题栏）。fixed=true 时窗口尺寸固定为 w×h（不可拉伸）。
    pub fn create(title: &str, app_id: &str, w: i32, h: i32, fixed: bool) -> Result<Window, String> {
        Window::create_inner(title, app_id, w, h, fixed, false, "app")
    }

    /// 创建带 qianyu 自绘标题栏（最小化 / 最大化 / 关闭 + 拖动移动）的顶层窗口
    pub fn create_app(title: &str, app_id: &str, w: i32, h: i32, fixed: bool, icon: &'static str) -> Result<Window, String> {
        Window::create_inner(title, app_id, w, h, fixed, true, icon)
    }

    fn create_inner(title: &str, app_id: &str, w: i32, h: i32, fixed: bool, titlebar: bool, icon: &'static str) -> Result<Window, String> {
        let mut wl = match Wl::connect() {
            Ok(w) => w,
            Err(e) => return Err(e),
        };
        wl.roundtrip();
        let evs = wl.take_events();
        for ev in evs {
            match ev {
                Ev::Global(iface, name, ver) => wl.bind_global(name, &iface, ver),
                Ev::Ping(obj, serial) => {
                    if wl.wm_base != 0 {
                        wl.wm_pong(serial);
                    } else {
                        let _ = obj;
                    }
                }
                _ => {}
            }
        }
        if wl.compositor == 0 || wl.shm == 0 || wl.wm_base == 0 {
            return Err("Wayland 合成器缺少 wl_compositor / wl_shm / xdg_wm_base 能力".to_string());
        }
        wl.roundtrip();
        for ev in wl.take_events() {
            if let Ev::Ping(_, serial) = ev {
                wl.wm_pong(serial);
            }
        }
        let surface = wl.create_surface();
        let xdg_surface = wl.alloc(Obj::XdgSurface);
        let mut b = Vec::new();
        b.extend(xdg_surface.to_le_bytes());
        b.extend(surface.to_le_bytes());
        wl.write_msg(wl.wm_base, 2, &b); // xdg_wm_base.get_xdg_surface
        let toplevel = wl.alloc(Obj::XdgToplevel);
        wl.write_msg(xdg_surface, 1, &toplevel.to_le_bytes()); // xdg_surface.get_toplevel
        if wl.deco_mgr != 0 {
            // 向合成器声明使用客户端自绘窗口装饰（qianyu 现代可爱标题栏）
            let deco = wl.alloc(Obj::XdgDecoration);
            let mut db = Vec::new();
            db.extend(deco.to_le_bytes());
            db.extend(toplevel.to_le_bytes());
            wl.write_msg(wl.deco_mgr, 1, &db);
            wl.write_msg(deco, 1, &1u32.to_le_bytes());
        }
        wl.xdg_set_title(toplevel, title);
        wl.xdg_set_app_id(toplevel, app_id);
        if fixed {
            wl.xdg_set_min_size(toplevel, w, h);
            wl.xdg_set_max_size(toplevel, w, h);
        }
        wl.surface_commit(surface);
        let mut win = Window {
            wl,
            surface,
            xdg_surface,
            toplevel,
            width: w,
            height: h,
            configured: false,
            closed: false,
            focused: false,
            pointer_x: 0.0,
            pointer_y: 0.0,
            pointer_inside: false,
            pointer_down: false,
            buffers: Vec::new(),
            pending_size: None,
            fixed,
            last_title: title.to_string(),
            titlebar,
            titlebar_hover: None,
            maximized: false,
            last_btn_serial: 0,
            icon,
        };
        let mut guard = 0;
        while !win.configured && !win.closed && guard < 400 {
            guard += 1;
            win.pump(500);
        }
        if win.closed || !win.configured {
            return Err("等待窗口 configure 失败（合成器未响应）".to_string());
        }
        Ok(win)
    }

    pub fn fd(&self) -> RawFd {
        self.wl.stream.as_raw_fd()
    }

    pub fn set_title(&mut self, s: &str) {
        if s != self.last_title {
            self.last_title = s.to_string();
            self.wl.xdg_set_title(self.toplevel, s);
        }
    }

    pub fn maximize(&mut self) {
        self.wl.write_msg(self.toplevel, 9, &[]);
    }
    pub fn unmaximize(&mut self) {
        self.wl.write_msg(self.toplevel, 10, &[]);
    }
    pub fn minimize(&mut self) {
        self.wl.write_msg(self.toplevel, 13, &[]);
    }

    pub fn close(&mut self) {
        if self.closed {
            return;
        }
        self.closed = true;
        for b in self.buffers.iter() {
            free_buffer(&mut self.wl, b);
        }
        self.buffers.clear();
        self.wl.write_msg(self.toplevel, 0, &[]);
        self.wl.write_msg(self.xdg_surface, 0, &[]);
        self.wl.surface_destroy(self.surface);
        let _ = self.wl.stream.flush();
    }

    /// 处理一次 Wayland 事件（最多等待 timeout_ms 毫秒），返回应用层输入事件
    pub fn pump(&mut self, timeout_ms: i32) -> Vec<Input> {
        self.wl.read_some(timeout_ms);
        let evs = self.wl.take_events();
        let mut out = Vec::new();
        for ev in evs {
            match ev {
                Ev::Global(iface, name, ver) => self.wl.bind_global(name, &iface, ver),
                Ev::Ping(_, serial) => self.wl.wm_pong(serial),
                Ev::TopConfigure { w, h, maximized, activated } => {
                    self.focused = activated;
                    if self.maximized != maximized {
                        self.maximized = maximized;
                        out.push(Input::Redraw);
                    }
                    if w > 0 && h > 0 {
                        self.pending_size = Some((w, h));
                    }
                }
                Ev::XdgConfigure(serial) => {
                    self.wl.xdg_ack(self.xdg_surface, serial);
                    let mut need = false;
                    if let Some((w, h)) = self.pending_size.take() {
                        if w != self.width || h != self.height || !self.configured {
                            self.width = w;
                            self.height = h;
                            need = true;
                        }
                    }
                    if !self.configured {
                        self.configured = true;
                        self.wl.set_input_region(self.surface, self.width, self.height);
                        self.wl.surface_commit(self.surface);
                    }
                    if need {
                        out.push(Input::Resize(self.width, self.height));
                    }
                }
                Ev::TopClose => out.push(Input::Close),
                Ev::Release(id) => {
                    if let Some(b) = self.buffers.iter_mut().find(|b| b.id == id) {
                        b.busy = false;
                    }
                    out.push(Input::Redraw);
                }
                Ev::Error(msg) => {
                    eprintln!("[qianyu-ui] Wayland 显示服务报错: {}", msg);
                    self.closed = true;
                    out.push(Input::Close);
                }
                Ev::Keymap(s) => self.wl.set_keymap(&s),
                Ev::Key(k) => {
                    if !k.alt {
                        out.push(Input::Key(k));
                    }
                }
                Ev::PointerEnter { surface, x, y } => {
                    if surface == self.surface {
                        self.pointer_inside = true;
                        self.pointer_x = x;
                        self.pointer_y = y;
                        out.push(Input::PointerEnter { x, y });
                    }
                }
                Ev::PointerLeave { surface } => {
                    if surface == self.surface {
                        self.pointer_inside = false;
                        if self.titlebar_hover.is_some() {
                            self.titlebar_hover = None;
                            out.push(Input::Redraw);
                        }
                        out.push(Input::PointerLeave);
                    }
                }
                Ev::PointerMotion { x, y } => {
                    if self.pointer_inside {
                        self.pointer_x = x;
                        self.pointer_y = y;
                        if self.titlebar {
                            let hov = hit_titlebar(self.width, x, y);
                            if hov != self.titlebar_hover {
                                self.titlebar_hover = hov;
                                out.push(Input::Redraw);
                            }
                        }
                        out.push(Input::PointerMotion { x, y });
                    }
                }
                Ev::PointerButton { serial, button, state } => {
                    let pressed = state == 1;
                    self.pointer_down = pressed;
                    if pressed {
                        self.last_btn_serial = serial;
                    }
                    if self.titlebar && pressed && button == 0x110 && self.pointer_y < TITLEBAR_H as f64 {
                        match hit_titlebar(self.width, self.pointer_x, self.pointer_y) {
                            Some(0) => self.minimize(),
                            Some(1) => self.toggle_maximize(),
                            Some(2) => {
                                self.close();
                                out.push(Input::Close);
                            }
                            Some(_) => self.begin_move(),
                            None => {}
                        }
                    } else {
                        out.push(Input::PointerButton { button, pressed });
                    }
                }
                Ev::Axis { v } => out.push(Input::Axis { v }),
                _ => {}
            }
        }
        out
    }

    /// 开始拖动窗口（由窗口管理器接管移动）
    pub fn begin_move(&mut self) {
        let mut b = Vec::new();
        b.extend(self.last_btn_serial.to_le_bytes());
        b.extend(self.wl.seat.to_le_bytes());
        self.wl.write_msg(self.toplevel, 5, &b);
    }

    pub fn toggle_maximize(&mut self) {
        if self.maximized {
            self.unmaximize();
        } else {
            self.maximize();
        }
    }

    pub fn title_state(&self) -> TitleState {
        TitleState {
            title: self.last_title.clone(),
            hover: self.titlebar_hover,
            maximized: self.maximized,
            focused: self.focused,
            icon: self.icon,
        }
    }
    /// 在空闲缓冲上渲染并提交。无可用缓冲时返回 false（等 Redraw 事件后重试）
    pub fn render<F: FnOnce(*mut c_void, i32, i32)>(&mut self, f: F) -> bool {
        if !self.configured || self.width <= 0 || self.height <= 0 {
            return false;
        }
        let w = self.width;
        let h = self.height;
        let mut idx = self.buffers.iter().position(|b| !b.busy && b.w == w && b.h == h);
        if idx.is_none() {
            // 清理尺寸不符且空闲的旧缓冲
            let wl = &mut self.wl;
            let mut keep = Vec::new();
            for b in self.buffers.drain(..) {
                if !b.busy && (b.w != w || b.h != h) {
                    free_buffer(wl, &b);
                } else {
                    keep.push(b);
                }
            }
            self.buffers = keep;
            if self.buffers.len() < 3 {
                if let Some(nb) = new_buffer(&mut self.wl, w, h) {
                    self.buffers.push(nb);
                    idx = Some(self.buffers.len() - 1);
                }
            }
        }
        let i = match idx {
            Some(i) => i,
            None => return false,
        };
        let (ptr, id) = {
            let b = &self.buffers[i];
            (b.ptr, b.id)
        };
        unsafe {
            let surf = cairo_image_surface_create_for_data(ptr, 0, w, h, w * 4);
            let cr = cairo_create(surf);
            f(cr, w, h);
            cairo_destroy(cr);
            cairo_surface_flush(surf);
            cairo_surface_destroy(surf);
        }
        self.buffers[i].busy = true;
        self.wl.surface_attach(self.surface, id, 0, 0);
        self.wl.surface_damage(self.surface, 0, 0, w, h);
        self.wl.surface_commit(self.surface);
        true
    }
}
// ───────────────────────────── 自绘标题栏与应用图标 ─────────────────────────────

pub const TITLEBAR_H: i32 = 46;

#[derive(Clone)]
pub struct TitleState {
    pub title: String,
    pub hover: Option<u8>, // 0 最小化 1 最大化 2 关闭 3 标题栏其他区域
    pub maximized: bool,
    pub focused: bool,
    pub icon: &'static str,
}

/// 标题栏命中检测：0 最小化，1 最大化，2 关闭，3 其他（拖动）；点击区域外返回 None
pub fn hit_titlebar(w: i32, x: f64, y: f64) -> Option<u8> {
    if y < 0.0 || y > TITLEBAR_H as f64 {
        return None;
    }
    let wf = w as f64;
    let cy = 23.0;
    for (i, cx) in [(2u8, wf - 30.0), (1, wf - 64.0), (0, wf - 96.0)] {
        let dx = x - cx;
        let dy = y - cy;
        if dx * dx + dy * dy <= 15.0 * 15.0 {
            return Some(i);
        }
    }
    Some(3)
}

/// 应用图标（圆角渐变方块 + 白色矢量图形），x/y 为左上角，s 为边长
pub unsafe fn draw_app_icon(cr: *mut c_void, x: f64, y: f64, s: f64, kind: &str) {
    let white = hx(0xFFFFFF, 0.96);
    let (c1, c2) = match kind {
        "terminal" => (0x5B4766u32, 0x2A1B29u32),
        "files" => (0xFFD98A, 0xF5B24A),
        "settings" => (0xC9B8FF, 0x9C86F0),
        "help" => (0x9FE3D0, 0x4FBF9F),
        "browser" => (0xFFB3CF, 0xFF7FAE),
        _ => (0xFF94BE, 0xFF7FAE),
    };
    grad_rrect(cr, x, y, s, s, s * 0.30, c1, c2);
    cairo_save(cr);
    cairo_translate(cr, x, y);
    let k = s / 64.0;
    cairo_scale(cr, k, k);
    cairo_set_line_cap(cr, 1);
    cairo_set_line_join(cr, 1);
    match kind {
        "terminal" => {
            cairo_new_path(cr);
            cairo_move_to(cr, 17.0, 20.0);
            cairo_line_to(cr, 28.0, 31.0);
            cairo_line_to(cr, 17.0, 42.0);
            set_col(cr, white);
            cairo_set_line_width(cr, 3.8);
            cairo_stroke(cr);
            line(cr, 31.0, 43.0, 46.0, 43.0, white, 3.8);
        }
        "files" => {
            let amber = hx(0xE79A2B, 0.95);
            fill_rrect(cr, 10.0, 16.0, 24.0, 14.0, 5.0, hx(0xFFFFFF, 0.82));
            fill_rrect(cr, 9.0, 22.0, 46.0, 31.0, 7.0, white);
            stroke_rrect(cr, 9.0, 22.0, 46.0, 31.0, 7.0, amber, 2.0);
            // 爱心
            cairo_new_path(cr);
            let (cx, cy, ss) = (32.0, 40.0, 6.5);
            cairo_move_to(cr, cx, cy + ss);
            cairo_curve_to(cr, cx - ss * 1.5, cy + ss * 0.1, cx - ss * 0.9, cy - ss * 1.1, cx, cy - ss * 0.35);
            cairo_curve_to(cr, cx + ss * 0.9, cy - ss * 1.1, cx + ss * 1.5, cy + ss * 0.1, cx, cy + ss);
            cairo_close_path(cr);
            set_col(cr, amber);
            cairo_fill(cr);
        }
        "settings" => {
            let hole = hx(0x9C86F0, 1.0);
            for i in 0..8 {
                let a = i as f64 * TAU / 8.0;
                cairo_save(cr);
                cairo_translate(cr, 32.0, 32.0);
                cairo_rotate(cr, a);
                fill_rrect(cr, -4.0, -22.0, 8.0, 12.0, 3.0, white);
                cairo_restore(cr);
            }
            fill_circle(cr, 32.0, 32.0, 15.0, white);
            fill_circle(cr, 32.0, 32.0, 6.5, hole);
        }
        "help" => {
            let spine = hx(0x3FB79A, 0.95);
            fill_rrect(cr, 13.0, 11.0, 38.0, 42.0, 6.0, white);
            line(cr, 21.0, 13.0, 21.0, 51.0, spine, 2.6);
            for yy in [24.0, 32.0, 40.0] {
                line(cr, 28.0, yy, 44.0, yy, spine, 2.4);
            }
        }
        "browser" => {
            fill_circle(cr, 32.0, 32.0, 19.0, white);
            let pk = hx(0xE0689A, 0.95);
            stroke_circle(cr, 32.0, 32.0, 19.0, pk, 2.4);
            cairo_save(cr);
            cairo_translate(cr, 32.0, 32.0);
            cairo_scale(cr, 0.46, 1.0);
            cairo_new_path(cr);
            cairo_arc(cr, 0.0, 0.0, 18.2, 0.0, TAU);
            set_col(cr, pk);
            cairo_set_line_width(cr, 2.2 / 0.46);
            cairo_stroke(cr);
            cairo_restore(cr);
            for dy in [-7.5f64, 7.5] {
                let half = (19.0f64 * 19.0 - dy * dy).sqrt() - 2.0;
                cairo_new_path(cr);
                cairo_move_to(cr, 32.0 - half, 32.0 + dy);
                cairo_curve_to(cr, 32.0 - half * 0.4, 32.0 + dy + 2.2, 32.0 + half * 0.4, 32.0 + dy + 2.2, 32.0 + half, 32.0 + dy);
                set_col(cr, pk);
                cairo_set_line_width(cr, 2.2);
                cairo_stroke(cr);
            }
            fill_circle(cr, 46.0, 15.0, 4.5, hx(0xFFE27A, 0.98));
        }
        _ => {
            fill_circle(cr, 32.0, 32.0, 16.0, hx(0xFFFFFF, 0.9));
        }
    }
    cairo_restore(cr);
}

/// 绘制 qianyu 现代可爱简约标题栏（高 46）：图标 + 标题 + 版本 + 最小化/最大化/关闭
/// dark=true 用于深色窗口（终端），dark=false 用于浅色窗口（文件管理器/设置/手册）
pub unsafe fn draw_titlebar(cr: *mut c_void, w: i32, st: &TitleState, dark: bool, base: u32) {
    let h = TITLEBAR_H as f64;
    let wf = w as f64;
    fill_bg(cr, w, TITLEBAR_H, hx(base, 1.0));
    // 左侧莓粉淡晕
    let pat = cairo_pattern_create_linear(0.0, 0.0, 260.0, 0.0);
    let c1 = if dark { hx(0xFF94BE, 0.10) } else { hx(0xFF94BE, 0.14) };
    cairo_pattern_add_color_stop_rgba(pat, 0.0, c1.0, c1.1, c1.2, c1.3);
    cairo_pattern_add_color_stop_rgba(pat, 1.0, c1.0, c1.1, c1.2, 0.0);
    cairo_rectangle(cr, 0.0, 0.0, 260.0, h);
    cairo_set_source(cr, pat);
    cairo_fill(cr);
    cairo_pattern_destroy(pat);

    draw_app_icon(cr, 12.0, 9.0, 28.0, st.icon);
    let tcol = if dark { hx(0xF7EEF3, if st.focused { 0.96 } else { 0.65 }) } else { hx(INK, if st.focused { 1.0 } else { 0.62 }) };
    text_l(cr, &st.title, 50.0, 23.0, "Noto Sans CJK SC Bold 13px", tcol);
    text_r(cr, "qianyu OS 1.0.0", wf - 122.0, 23.0, "Noto Sans CJK SC Medium 11px", if dark { hx(0xFFFFFF, 0.42) } else { hx(INK2, 0.85) });

    // 底部细分隔线
    line(cr, 0.0, h - 0.5, wf, h - 0.5, if dark { hx(0xFFFFFF, 0.08) } else { hx(PINK_LINE, 1.0) }, 1.0);

    // 三颗圆按钮：最小化 / 最大化 / 关闭
    let cy = 23.0;
    let def_glyph = if dark { hx(0xF7EEF3, 0.82) } else { hx(0x6E5461, 0.95) };
    let hover_bg = if dark { hx(0xFFFFFF, 0.14) } else { hx(0xFFE3EE, 1.0) };
    // 最小化
    if st.hover == Some(0) {
        fill_circle(cr, wf - 96.0, cy, 14.0, hover_bg);
    }
    line(cr, wf - 96.0 - 5.0, cy + 0.5, wf - 96.0 + 5.0, cy + 0.5, def_glyph, 1.9);
    // 最大化 / 还原
    if st.hover == Some(1) {
        fill_circle(cr, wf - 64.0, cy, 14.0, hover_bg);
    }
    if st.maximized {
        stroke_rrect(cr, wf - 64.0 - 3.5, cy - 5.5, 9.0, 9.0, 2.0, def_glyph, 1.7);
        stroke_rrect(cr, wf - 64.0 - 6.5, cy - 2.5, 8.0, 8.0, 2.0, def_glyph, 1.7);
    } else {
        stroke_rrect(cr, wf - 64.0 - 4.5, cy - 4.5, 9.0, 9.0, 2.2, def_glyph, 1.8);
    }
    // 关闭
    if st.hover == Some(2) {
        fill_circle(cr, wf - 30.0, cy, 14.0, hx(0xFF6B8E, 1.0));
    }
    let xcol = if st.hover == Some(2) { hx(0xFFFFFF, 0.98) } else { def_glyph };
    line(cr, wf - 30.0 - 4.6, cy - 4.6, wf - 30.0 + 4.6, cy + 4.6, xcol, 1.9);
    line(cr, wf - 30.0 + 4.6, cy - 4.6, wf - 30.0 - 4.6, cy + 4.6, xcol, 1.9);
}