// qianyu-terminal — qianyu OS 1.0.0 自研终端
// 真实 PTY（posix_openpt + /bin/bash）、手写 Wayland 线协议（qianyu-ui）、cairo/pango 绘制。
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::{c_char, c_int, c_void, CString};
use std::fs::File;
use std::io::{Read, Write};
use std::os::unix::io::{AsRawFd, FromRawFd};
use std::ptr::null;

const FONT: &str = "Noto Sans Mono CJK SC 14px";
const PAD_X: f64 = 16.0;
const BG: u32 = 0x2A1B29; // 深葡萄夜
const FG: u32 = 0xF7EEF3;
const PINK: u32 = 0xFF94BE;
const HIST_MAX: usize = 2000;

extern "C" {
    fn cairo_pattern_create_linear(x0: f64, y0: f64, x1: f64, y1: f64) -> *mut c_void;
    fn cairo_pattern_add_color_stop_rgba(pat: *mut c_void, offset: f64, r: f64, g: f64, b: f64, a: f64);
    fn cairo_pattern_destroy(pat: *mut c_void);
    fn cairo_set_source_rgba(cr: *mut c_void, r: f64, g: f64, b: f64, a: f64);
    fn cairo_set_source(cr: *mut c_void, pat: *mut c_void);
    fn cairo_rectangle(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64);
    fn cairo_fill(cr: *mut c_void);
    fn cairo_save(cr: *mut c_void);
    fn cairo_restore(cr: *mut c_void);
}

extern "C" {
    fn posix_openpt(flags: c_int) -> c_int;
    fn grantpt(fd: c_int) -> c_int;
    fn unlockpt(fd: c_int) -> c_int;
    fn ptsname_r(fd: c_int, buf: *mut c_char, len: usize) -> c_int;
    fn open(path: *const c_char, flags: c_int, ...) -> c_int;
    fn fork() -> c_int;
    fn setsid() -> c_int;
    fn ioctl(fd: c_int, req: u64, ...) -> c_int;
    fn dup2(a: c_int, b: c_int) -> c_int;
    fn setenv(name: *const c_char, val: *const c_char, overwrite: c_int) -> c_int;
    fn chdir(path: *const c_char) -> c_int;
    fn execvp(file: *const c_char, argv: *const *const c_char) -> c_int;
    fn _exit(code: c_int) -> !;
}

#[repr(C)]
struct Winsize {
    ws_row: u16,
    ws_col: u16,
    ws_xpixel: u16,
    ws_ypixel: u16,
}

const O_RDWR: c_int = 2;
const O_NOCTTY: c_int = 256;
const O_NONBLOCK: c_int = 2048;
const TIOCSCTTY: u64 = 0x540E;
const TIOCSWINSZ: u64 = 0x5414;

struct Pty {
    file: File,
}

fn spawn_pty(rows: u16, cols: u16) -> Option<Pty> {
    unsafe {
        let mfd = posix_openpt(O_RDWR | O_NOCTTY | O_NONBLOCK);
        if mfd < 0 {
            return None;
        }
        if grantpt(mfd) != 0 || unlockpt(mfd) != 0 {
            return None;
        }
        let mut namebuf = [0i8; 128];
        if ptsname_r(mfd, namebuf.as_mut_ptr(), namebuf.len()) != 0 {
            return None;
        }
        let shell = std::env::var("SHELL").unwrap_or_else(|_| "/bin/bash".to_string());
        let home = std::env::var("HOME").unwrap_or_else(|_| "/root".to_string());
        let pid = fork();
        if pid == 0 {
            setsid();
            let sfd = open(namebuf.as_ptr(), O_RDWR);
            if sfd < 0 {
                _exit(1);
            }
            ioctl(sfd, TIOCSCTTY, 0i32);
            let ws = Winsize { ws_row: rows, ws_col: cols, ws_xpixel: 0, ws_ypixel: 0 };
            ioctl(sfd, TIOCSWINSZ, &ws as *const Winsize);
            dup2(sfd, 0);
            dup2(sfd, 1);
            dup2(sfd, 2);
            if sfd > 2 {
                close(sfd);
            }
            if mfd > 2 {
                close(mfd);
            }
            let k = CString::new("TERM").unwrap();
            let v = CString::new("xterm-256color").unwrap();
            setenv(k.as_ptr(), v.as_ptr(), 1);
            let k2 = CString::new("LANG").unwrap();
            let v2 = CString::new("zh_CN.UTF-8").unwrap();
            setenv(k2.as_ptr(), v2.as_ptr(), 0);
            let h = CString::new(home).unwrap();
            chdir(h.as_ptr());
            let sh = CString::new(shell.clone()).unwrap_or_else(|_| CString::new("/bin/bash").unwrap());
            let a0 = CString::new(shell.rsplit('/').next().unwrap_or("sh")).unwrap();
            let a1 = CString::new("-i").unwrap();
            let argv = [a0.as_ptr(), a1.as_ptr(), null()];
            execvp(sh.as_ptr(), argv.as_ptr());
            _exit(127);
        }
        if pid < 0 {
            return None;
        }
        Some(Pty { file: File::from_raw_fd(mfd) })
    }
}

extern "C" {
    fn close(fd: c_int) -> c_int;
}

fn set_winsize(fd: c_int, rows: u16, cols: u16) {
    let ws = Winsize { ws_row: rows, ws_col: cols, ws_xpixel: 0, ws_ypixel: 0 };
    unsafe {
        ioctl(fd, TIOCSWINSZ, &ws as *const Winsize);
    }
}

// ───────────────────────────── 终端模型 ─────────────────────────────

#[derive(Clone, Copy)]
struct Cell {
    ch: char,
    w: u8, // 1 普通；2 宽字符（占两列）；0 宽字符的续列
}

const BLANK: Cell = Cell { ch: ' ', w: 1 };

struct Term {
    rows: usize,
    cols: usize,
    grid: Vec<Vec<Cell>>,
    hist: Vec<Vec<Cell>>,
    row: usize,
    col: usize,
    state: u8, // 0 正常 1 ESC 2 CSI 4 UTF8 5 OSC 6 跳过一个字符
    csi: String,
    utf: Vec<u8>,
    utf_need: usize,
    scroll: usize, // 向上滚动的行数（0 = 跟随最新输出）
}

fn char_w(c: char) -> u8 {
    let u = c as u32;
    let wide = (0x1100..=0x115F).contains(&u)
        || (0x2E80..=0xA4CF).contains(&u)
        || (0xAC00..=0xD7A3).contains(&u)
        || (0xF900..=0xFAFF).contains(&u)
        || (0xFE30..=0xFE4F).contains(&u)
        || (0xFF00..=0xFF60).contains(&u)
        || (0xFFE0..=0xFFE6).contains(&u)
        || (0x1F300..=0x1FAFF).contains(&u);
    if wide {
        2
    } else {
        1
    }
}

impl Term {
    fn new(rows: usize, cols: usize) -> Term {
        let rows = rows.max(2);
        let cols = cols.max(10);
        Term {
            rows,
            cols,
            grid: vec![vec![BLANK; cols]; rows],
            hist: Vec::new(),
            row: 0,
            col: 0,
            state: 0,
            csi: String::new(),
            utf: Vec::new(),
            utf_need: 0,
            scroll: 0,
        }
    }

    fn blank_line(&self) -> Vec<Cell> {
        vec![BLANK; self.cols]
    }

    fn scroll_up(&mut self) {
        let top = self.grid.remove(0);
        if self.hist.len() >= HIST_MAX {
            self.hist.remove(0);
        }
        self.hist.push(top);
        self.grid.push(self.blank_line());
    }

    fn line_feed(&mut self) {
        if self.row + 1 >= self.rows {
            self.scroll_up();
            self.row = self.rows - 1;
        } else {
            self.row += 1;
        }
    }

    fn put(&mut self, c: char) {
        let w = char_w(c) as usize;
        if self.col + w > self.cols {
            self.col = 0;
            self.line_feed();
        }
        if self.row >= self.rows {
            self.row = self.rows - 1;
        }
        if self.col >= self.cols {
            return;
        }
        self.grid[self.row][self.col] = Cell { ch: c, w: w as u8 };
        if w == 2 && self.col + 1 < self.cols {
            self.grid[self.row][self.col + 1] = Cell { ch: '\0', w: 0 };
        }
        self.col += w;
        if self.col >= self.cols {
            self.col = 0;
            self.line_feed();
        }
        self.scroll = 0;
    }

    fn ctrl(&mut self, b: u8) {
        self.scroll = 0;
        match b {
            b'\r' => self.col = 0,
            b'\n' | 0x0b | 0x0c => self.line_feed(),
            b'\x08' => self.col = self.col.saturating_sub(1),
            b'\t' => {
                let next = (self.col / 8 + 1) * 8;
                self.col = next.min(self.cols - 1);
            }
            0x07 | 0x0e | 0x0f => {}
            _ => {}
        }
    }

    fn erase_line(&mut self, row: usize, from: usize, to: usize) {
        if row >= self.rows {
            return;
        }
        let cols = self.cols;
        let r = &mut self.grid[row.min(self.rows - 1)];
        for i in from.min(cols)..to.min(cols) {
            r[i] = BLANK;
        }
    }

    fn feed(&mut self, data: &[u8]) {
        for &b in data {
            match self.state {
                0 => {
                    if b == 0x1b {
                        self.state = 1;
                        self.csi.clear();
                    } else if b < 0x20 || b == 0x7f {
                        self.ctrl(b);
                    } else if b < 0x80 {
                        self.put(b as char);
                    } else {
                        self.utf.clear();
                        self.utf.push(b);
                        self.utf_need = if b >= 0xf0 {
                            4
                        } else if b >= 0xe0 {
                            3
                        } else {
                            2
                        };
                        self.state = 4;
                    }
                }
                1 => match b {
                    b'[' => {
                        self.state = 2;
                        self.csi.clear();
                    }
                    b']' => {
                        self.state = 5;
                    }
                    b'(' | b')' | b'*' | b'+' => self.state = 6,
                    _ => self.state = 0,
                },
                2 => {
                    if (0x40..=0x7e).contains(&b) {
                        self.csi_dispatch(b as char);
                        self.state = 0;
                    } else {
                        self.csi.push(b as char);
                        if self.csi.len() > 48 {
                            self.csi.clear();
                        }
                    }
                }
                4 => {
                    self.utf.push(b);
                    if self.utf.len() >= self.utf_need {
                        let decoded: Option<char> = std::str::from_utf8(&self.utf).ok().and_then(|s| s.chars().next());
                        if let Some(c) = decoded {
                            self.put(c);
                        }
                        self.utf.clear();
                        self.state = 0;
                    }
                }
                5 => {
                    if b == 0x07 {
                        self.state = 0;
                    } else if b == 0x1b {
                        self.state = 1;
                    }
                }
                _ => self.state = 0,
            }
        }
    }

    fn csi_dispatch(&mut self, fin: char) {
        let mut nums: Vec<usize> = Vec::new();
        let mut cur = String::new();
        for ch in self.csi.chars() {
            if ch.is_ascii_digit() {
                cur.push(ch);
            } else if ch == ';' {
                nums.push(cur.parse().unwrap_or(0));
                cur.clear();
            } else if ch == '?' || ch == '>' || ch == '!' {
                // 私有序列（如 ?2004h）忽略
                return;
            }
        }
        if !cur.is_empty() || !nums.is_empty() {
            nums.push(cur.parse().unwrap_or(0));
        }
        let p0 = nums.first().copied().unwrap_or(0);
        let p1 = nums.get(1).copied().unwrap_or(0);
        match fin {
            'H' | 'f' => {
                self.row = p0.saturating_sub(1).min(self.rows - 1);
                self.col = p1.saturating_sub(1).min(self.cols - 1);
            }
            'A' => self.row = self.row.saturating_sub(p0.max(1)),
            'B' | 'e' => self.row = (self.row + p0.max(1)).min(self.rows - 1),
            'C' | 'a' => self.col = (self.col + p0.max(1)).min(self.cols - 1),
            'D' => self.col = self.col.saturating_sub(p0.max(1)),
            'E' => {
                self.row = (self.row + p0.max(1)).min(self.rows - 1);
                self.col = 0;
            }
            'F' => {
                self.row = self.row.saturating_sub(p0.max(1));
                self.col = 0;
            }
            'G' | '`' => self.col = p0.saturating_sub(1).min(self.cols - 1),
            'd' => self.row = p0.saturating_sub(1).min(self.rows - 1),
            'J' => match p0 {
                0 => {
                    let c = self.col;
                    let r = self.row;
                    self.erase_line(r, c, self.cols);
                    for rr in r + 1..self.rows {
                        self.erase_line(rr, 0, self.cols);
                    }
                }
                1 => {
                    let c = self.col;
                    let r = self.row;
                    for rr in 0..r {
                        self.erase_line(rr, 0, self.cols);
                    }
                    self.erase_line(r, 0, c + 1);
                }
                _ => {
                    for rr in 0..self.rows {
                        self.erase_line(rr, 0, self.cols);
                    }
                }
            },
            'K' => {
                let c = self.col;
                let r = self.row;
                match p0 {
                    0 => self.erase_line(r, c, self.cols),
                    1 => self.erase_line(r, 0, c + 1),
                    _ => self.erase_line(r, 0, self.cols),
                }
            }
            'X' => {
                let n = p0.max(1);
                let c = self.col;
                self.erase_line(self.row, c, c + n);
            }
            _ => {}
        }
    }

    fn resize(&mut self, rows: usize, cols: usize) {
        let rows = rows.max(2);
        let cols = cols.max(10);
        if rows == self.rows && cols == self.cols {
            return;
        }
        let mut g = vec![vec![BLANK; cols]; rows];
        for r in 0..rows.min(self.rows) {
            for c in 0..cols.min(self.cols) {
                g[r][c] = self.grid[r][c];
            }
        }
        self.grid = g;
        self.rows = rows;
        self.cols = cols;
        self.row = self.row.min(rows - 1);
        self.col = self.col.min(cols - 1);
        self.scroll = 0;
    }

    /// 视图第 i 行（0..rows）对应的全局行号；scroll=0 为实时屏幕
    fn view_index(&self, i: usize) -> Option<usize> {
        let total = self.hist.len() + self.rows;
        let start = total.saturating_sub(self.rows + self.scroll.min(self.hist.len()));
        let idx = start + i;
        if idx < total {
            Some(idx)
        } else {
            None
        }
    }

    fn line_cells(&self, global: usize) -> Option<&Vec<Cell>> {
        if global < self.hist.len() {
            Some(&self.hist[global])
        } else {
            let r = global - self.hist.len();
            self.grid.get(r)
        }
    }

    fn line_text(cells: &[Cell]) -> String {
        let mut s = String::with_capacity(cells.len());
        for c in cells {
            if c.w != 0 {
                s.push(c.ch);
            }
        }
        while s.ends_with(' ') {
            s.pop();
        }
        s
    }
}

// ───────────────────────────── 绘制 ─────────────────────────────

struct Metrics {
    cw: f64,
    lh: f64,
}

fn metrics() -> Metrics {
    let (w, _) = measure("MMMMMMMMMM", FONT);
    let (_, h) = measure("M国", FONT);
    Metrics { cw: (w.max(1) as f64) / 10.0, lh: (h.max(1) as f64) + 6.0 }
}

unsafe fn draw_terminal(cr: *mut c_void, w: i32, h: i32, t: &Term, m: &Metrics, focused: bool, ts: &TitleState) {
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, true, BG);
    let _ = focused;
    cairo_save(cr);
    clip_rect(cr, 0.0, 46.0, w as f64, (h as f64) - 46.0);
    let y0 = 52.0;
    for i in 0..t.rows {
        let gi = match t.view_index(i) {
            Some(g) => g,
            None => continue,
        };
        if let Some(cells) = t.line_cells(gi) {
            let s = Term::line_text(cells);
            if !s.is_empty() {
                let y = y0 + i as f64 * m.lh;
                text_at(cr, &s, PAD_X, y, FONT, hx(FG, 0.96));
            }
        }
    }
    if t.scroll == 0 {
        let cy = y0 + t.row as f64 * m.lh;
        let mut prefix = String::new();
        if let Some(cells) = t.grid.get(t.row) {
            for c in cells.iter().take(t.col) {
                if c.w != 0 {
                    prefix.push(c.ch);
                }
            }
        }
        let (pw, _) = text_size(cr, &prefix, FONT);
        let cx = PAD_X + pw as f64;
        let col = if focused { hx(PINK, 0.95) } else { hx(0xFFFFFF, 0.45) };
        fill_rrect(cr, cx, cy - 1.0, m.cw * 0.92, m.lh - 3.0, 2.5, col);
    }
    cairo_restore(cr);

    // 滚动条（有历史时显示）
    let total = t.hist.len() + t.rows;
    if total > t.rows {
        let avail = (h as f64) - 58.0;
        let start = total.saturating_sub(t.rows + t.scroll.min(t.hist.len()));
        let f0 = start as f64 / total as f64;
        let f1 = (start + t.rows) as f64 / total as f64;
        draw_scrollbar(cr, (w as f64) - 12.0, 52.0, avail, f0, f1, hx(PINK, 0.55));
    }
}

// ───────────────────────────── 键盘 ─────────────────────────────

const KS_BACKSPACE: u32 = 0xff08;
const KS_TAB: u32 = 0xff09;
const KS_RETURN: u32 = 0xff0d;
const KS_ESCAPE: u32 = 0xff1b;
const KS_HOME: u32 = 0xff50;
const KS_LEFT: u32 = 0xff51;
const KS_UP: u32 = 0xff52;
const KS_RIGHT: u32 = 0xff53;
const KS_DOWN: u32 = 0xff54;
const KS_PGUP: u32 = 0xff55;
const KS_PGDN: u32 = 0xff56;
const KS_END: u32 = 0xff57;
const KS_INSERT: u32 = 0xff63;
const KS_DELETE: u32 = 0xff9f;

fn key_bytes(k: &KeyInput, t: &mut Term) -> Vec<u8> {
    if k.shift && k.keysym == KS_PGUP {
        t.scroll = (t.scroll + t.rows).min(t.hist.len());
        return Vec::new();
    }
    if k.shift && k.keysym == KS_PGDN {
        t.scroll = t.scroll.saturating_sub(t.rows);
        return Vec::new();
    }
    t.scroll = 0;
    let seq: Option<&[u8]> = match k.keysym {
        KS_BACKSPACE => Some(b"\x7f"),
        KS_TAB => Some(b"\t"),
        KS_RETURN => Some(b"\r"),
        KS_ESCAPE => Some(b"\x1b"),
        KS_HOME => Some(b"\x1b[H"),
        KS_END => Some(b"\x1b[F"),
        KS_LEFT => Some(b"\x1b[D"),
        KS_RIGHT => Some(b"\x1b[C"),
        KS_UP => Some(b"\x1b[A"),
        KS_DOWN => Some(b"\x1b[B"),
        KS_PGUP => Some(b"\x1b[5~"),
        KS_PGDN => Some(b"\x1b[6~"),
        KS_INSERT => Some(b"\x1b[2~"),
        KS_DELETE => Some(b"\x1b[3~"),
        _ => None,
    };
    if let Some(s) = seq {
        return s.to_vec();
    }
    if k.text.is_empty() {
        return Vec::new();
    }
    if k.ctrl {
        let mut out = Vec::new();
        for c in k.text.chars() {
            let u = c as u32;
            if u == 0 {
                continue;
            }
            if u < 0x20 {
                out.push(u as u8);
            } else if u < 0x80 {
                out.push((u & 0x1f) as u8);
            }
        }
        return out;
    }
    k.text.as_bytes().to_vec()
}

// ───────────────────────────── 预览 ─────────────────────────────

fn preview(dir: &str) -> i32 {
    let m = metrics();
    let (pw, ph) = (920, 580);
    let cols = (((pw as f64) - PAD_X * 2.0) / m.cw) as usize;
    let rows = (((ph as f64) - 52.0 - 12.0) / m.lh) as usize;
    let mut t = Term::new(rows, cols);
    let sample = concat!(
        "qianyu OS 1.0.0 终端 · 蒙阴乾羽网络科技有限公司\r\n",
        "输入 帮助 或执行 ls 查看文件列表\r\n\r\n",
        "root@qianyu:~# ls\r\n",
        "桌面  文档  下载  图片  音乐  视频  回收站\r\n\r\n",
        "root@qianyu:~# uname -a\r\n",
        "Linux qianyu 6.8.12-qianyu #1 SMP x86_64 GNU/Linux\r\n\r\n",
        "root@qianyu:~# echo \"你好，乾羽！\"\r\n",
        "你好，乾羽！\r\n\r\n",
        "root@qianyu:~# ",
    );
    t.feed(sample.as_bytes());
    let path = format!("{}/terminal.png", dir);
    unsafe {
        let ts = TitleState { title: "终端 — qianyu OS".to_string(), hover: None, maximized: false, focused: true, icon: "terminal" };
        let surf = with_image(pw, ph, |cr, w, h| {
            draw_terminal(cr, w, h, &t, &m, true, &ts);
        });
        write_png(surf, &path)
    }
}

fn calc_size(w: i32, h: i32, m: &Metrics) -> (usize, usize) {
    let cols = (((w as f64) - PAD_X * 2.0) / m.cw).max(10.0) as usize;
    let rows = (((h as f64) - 52.0 - 12.0) / m.lh).max(2.0) as usize;
    (rows, cols)
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("qianyu-terminal 1.0.0");
        return;
    }
    if let Some(pos) = args.iter().position(|a| a == "--preview") {
        let dir = args.get(pos + 1).cloned().unwrap_or_else(|| "/tmp".to_string());
        let r = preview(&dir);
        std::process::exit(if r == 0 { 0 } else { 1 });
    }

    let m = metrics();
    let mut win = match Window::create_app("终端 — qianyu OS", "qianyu-terminal", 920, 580, false, "terminal") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-terminal] 启动失败: {}", e);
            std::process::exit(1);
        }
    };
    let (r0, c0) = calc_size(win.width, win.height, &m);
    let mut term = Term::new(r0, c0);
    win.focused = true;
    let pty = spawn_pty(r0 as u16, c0 as u16);
    let mut dirty = true;
    let mut pending_winsize: Option<(usize, usize)> = if pty.is_some() { Some((r0, c0)) } else { None };
    if pty.is_none() {
        term.feed("无法启动终端会话（PTY 创建失败）。\r\n".as_bytes());
        eprintln!("[qianyu-terminal] PTY 创建失败");
    }
    let mut cursor_visible = true;
    loop {
        if win.closed {
            break;
        }
        if let Some(p) = pty.as_ref() {
            let mut buf = [0u8; 4096];
            loop {
                match (&p.file).read(&mut buf) {
                    Ok(0) => break,
                    Ok(n) => {
                        term.feed(&buf[..n]);
                        dirty = true;
                    }
                    Err(ref e) if e.kind() == std::io::ErrorKind::WouldBlock || e.kind() == std::io::ErrorKind::Interrupted => break,
                    Err(_) => {
                        term.feed("\r\n[终端会话已结束]\r\n".as_bytes());
                        dirty = true;
                        break;
                    }
                }
            }
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw_terminal(cr, w, h, &term, &m, true, &ts) }) {
                dirty = false;
            }
        }
        let evs = win.pump(if dirty { 8 } else { 25 });
        for ev in evs {
            match ev {
                Input::Close => {
                    win.close();
                }
                Input::Redraw => dirty = true,
                Input::Resize(w, h) => {
                    let (r, c) = calc_size(w, h, &m);
                    term.resize(r, c);
                    pending_winsize = Some((r, c));
                    dirty = true;
                }
                Input::PointerEnter { .. } => {
                    win.focused = true;
                }
                Input::PointerLeave => {
                    win.focused = false;
                    dirty = true;
                }
                Input::PointerButton { .. } => {
                    win.focused = true;
                    dirty = true;
                }
                Input::Axis { v } => {
                    let step = 3usize;
                    if v > 0.0 {
                        term.scroll = term.scroll.saturating_sub(step);
                    } else if v < 0.0 {
                        term.scroll = (term.scroll + step).min(term.hist.len());
                    }
                    dirty = true;
                }
                Input::Key(k) => {
                    if let Some(p) = pty.as_ref() {
                        let bytes = key_bytes(&k, &mut term);
                        if !bytes.is_empty() {
                            let _ = (&p.file).write_all(&bytes);
                        }
                    }
                    dirty = true;
                }
                _ => {}
            }
        }
        if let (Some(p), Some((r, c))) = (pty.as_ref(), pending_winsize.take()) {
            set_winsize(p.file.as_raw_fd(), r as u16, c as u16);
        }
    }
}