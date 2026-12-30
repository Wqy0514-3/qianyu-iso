// qianyu-apk — qianyu OS 1.0.0 安卓应用安装器（纯 Rust + qianyu-ui，内置 Waydroid 安卓环境）
// 用法：
//   qianyu-apk <文件.apk>                  图形界面：查看信息 → 「安装并运行」→ 桌面快捷方式 + 启动
//   qianyu-apk --cli <文件.apk>            命令行静默安装并启动
//   qianyu-apk --launch <标识>             启动已安装的安卓应用
//   qianyu-apk --uninstall <标识>          卸载应用（安卓系统内卸载 + 删除桌面快捷方式）
//   qianyu-apk --permissions <标识>        图形界面：权限管理（授予 / 撤销敏感权限）
//   qianyu-apk --info <文件.apk>           输出应用信息（键=值）
//   qianyu-apk --preview <目录>            渲染界面预览 PNG（开发验证用）
// 作者：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn

use qianyu_ui::*;
use std::ffi::c_void;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const BG: u32 = PAPER;
const LOG: &str = "/var/log/qianyu/android.log";
const WAYDROID: &str = "/usr/bin/waydroid";
const INSPECT: &str = "/usr/lib/qianyu/apk-inspect.py";

// 常见需要用户授权的敏感权限（中文名 + 说明）
const DANGEROUS: [(&str, &str, &str); 11] = [
    ("android.permission.CAMERA", "相机", "拍照与扫描二维码"),
    ("android.permission.RECORD_AUDIO", "麦克风", "录音与语音输入"),
    ("android.permission.ACCESS_FINE_LOCATION", "位置信息", "获取精确位置"),
    ("android.permission.READ_CONTACTS", "通讯录", "读取联系人"),
    ("android.permission.READ_CALENDAR", "日历", "读取日程"),
    ("android.permission.READ_MEDIA_IMAGES", "照片与视频", "读取相册中的图片和视频"),
    ("android.permission.READ_MEDIA_VIDEO", "视频", "读取相册中的视频"),
    ("android.permission.READ_MEDIA_AUDIO", "音乐与音频", "读取设备中的音频文件"),
    ("android.permission.READ_EXTERNAL_STORAGE", "存储空间", "读取手机存储中的文件"),
    ("android.permission.SEND_SMS", "短信", "发送短信"),
    ("android.permission.READ_PHONE_STATE", "电话状态", "读取电话与设备状态"),
];

fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/root".to_string()))
}
fn apps_dir() -> PathBuf {
    home().join(".local/share/qianyu/apps")
}
fn desk_dir() -> PathBuf {
    home().join(".local/share/qianyu/desktop")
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

fn unix_now() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
}

fn q(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

fn append_log(txt: &str) {
    let _ = fs::create_dir_all("/var/log/qianyu");
    let _ = fs::OpenOptions::new().create(true).append(true).open(LOG).map(|mut f| {
        use std::io::Write as _;
        let _ = writeln!(f, "[{}] {}", unix_now(), txt);
    });
}

fn text_file(p: &Path) -> String {
    fs::read_to_string(p).unwrap_or_default()
}

// ───────────────────────────── 应用信息（APK 解析） ─────────────────────────────

#[derive(Clone, Default)]
struct ApkInfo {
    path: String,
    file_stem: String,
    package: String,
    name: String,
    version: String,
    version_code: String,
    perms: Vec<String>,
    size: u64,
}

fn is_valid_pkg(s: &str) -> bool {
    !s.is_empty() && s.len() <= 128 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '.' || c == '_')
}

fn read_apk_info(p: &Path) -> Result<ApkInfo, String> {
    if !p.is_file() {
        return Err(format!("找不到文件：{}", p.display()));
    }
    let size = fs::metadata(p).map(|m| m.len()).unwrap_or(0);
    // 校验 ZIP 头（PK\x03\x04）
    {
        use std::io::Read as _;
        let mut f = fs::File::open(p).map_err(|e| format!("无法读取文件：{}", e))?;
        let mut magic = [0u8; 4];
        f.read_exact(&mut magic).map_err(|_| "文件太小，不是有效的安卓应用安装包（.apk）".to_string())?;
        if &magic[0..2] != b"PK" {
            return Err("不是有效的安卓应用安装包（缺少压缩包文件头）".to_string());
        }
    }
    let mut info = ApkInfo {
        path: p.to_string_lossy().to_string(),
        file_stem: p.file_stem().and_then(|s| s.to_str()).unwrap_or("安卓应用").to_string(),
        size,
        ..Default::default()
    };
    // 调用内置 Python 辅助脚本解析 AndroidManifest.xml / resources.arsc
    let py = if Path::new("/usr/bin/python3").exists() { "/usr/bin/python3" } else { "python3" };
    let out = Command::new(py)
        .arg(INSPECT)
        .arg(p)
        .stdin(Stdio::null())
        .output()
        .map_err(|e| format!("无法解析安装包（读取程序启动失败：{}）", e))?;
    if !out.status.success() {
        let e = String::from_utf8_lossy(&out.stderr);
        let o = String::from_utf8_lossy(&out.stdout);
        let msg = if !o.trim().is_empty() { o } else { e };
        return Err(format!("不是有效的安卓应用安装包：{}", msg.trim()));
    }
    let txt = String::from_utf8_lossy(&out.stdout).to_string();
    for line in txt.lines() {
        if let Some(pos) = line.find('=') {
            let k = &line[..pos];
            let v = &line[pos + 1..];
            match k {
                "package" => info.package = v.trim().to_string(),
                "name" => info.name = v.trim().to_string(),
                "version" => info.version = v.trim().to_string(),
                "version_code" => info.version_code = v.trim().to_string(),
                "perms" => {
                    info.perms = v
                        .split(',')
                        .map(|s| s.trim().to_string())
                        .filter(|s| !s.is_empty())
                        .collect()
                }
                _ => {}
            }
        }
    }
    if info.name.is_empty() {
        info.name = info.file_stem.clone();
    }
    if !is_valid_pkg(&info.package) {
        return Err("无法识别应用包名，请确认这是完整的安卓安装包（.apk）".to_string());
    }
    if info.version.is_empty() {
        info.version = if info.version_code.is_empty() { "未知".to_string() } else { format!("构建 {}", info.version_code) };
    }
    Ok(info)
}

fn slugify(base: &str) -> String {
    let mut s = String::new();
    for ch in base.chars() {
        if ch.is_ascii_alphanumeric() {
            s.push(ch.to_ascii_lowercase());
        } else if !s.ends_with('_') && !s.is_empty() {
            s.push('_');
        }
        if s.len() >= 40 {
            break;
        }
    }
    let s = s.trim_matches('_').to_string();
    if s.is_empty() {
        "apk".to_string()
    } else {
        s
    }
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

#[derive(Clone, Default)]
struct Meta {
    slug: String,
    name: String,
    package: String,
    version: String,
    perms: Vec<String>,
}

fn read_meta(slug: &str) -> Option<Meta> {
    let p = apps_dir().join(slug).join("meta.conf");
    let txt = fs::read_to_string(p).ok()?;
    let mut m = Meta { slug: slug.to_string(), ..Default::default() };
    for line in txt.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if let Some(pos) = line.find('=') {
            let k = line[..pos].trim();
            let v = line[pos + 1..].trim().to_string();
            match k {
                "slug" => m.slug = v,
                "name" => m.name = v,
                "package" => m.package = v,
                "version" => m.version = v,
                "perms" => {
                    m.perms = v
                        .split(',')
                        .map(|x| x.trim().to_string())
                        .filter(|x| !x.is_empty())
                        .collect()
                }
                _ => {}
            }
        }
    }
    if !is_valid_pkg(&m.package) {
        return None;
    }
    Some(m)
}

fn find_slug_by_pkg(pkg: &str) -> Option<String> {
    let rd = fs::read_dir(apps_dir()).ok()?;
    for e in rd.flatten() {
        if let Some(name) = e.file_name().to_str() {
            if let Some(m) = read_meta(name) {
                if m.package == pkg {
                    return Some(m.slug);
                }
            }
        }
    }
    None
}

fn declared_dangerous(perms: &[String]) -> Vec<(&'static str, &'static str, &'static str)> {
    DANGEROUS
        .iter()
        .filter(|d| perms.iter().any(|p| p == d.0))
        .map(|d| (d.0, d.1, d.2))
        .collect()
}

// ───────────────────────────── Waydroid 安卓环境 ─────────────────────────────

fn sh(cmd: &str) -> (i32, String) {
    match Command::new("/bin/sh")
        .arg("-c")
        .arg(cmd)
        .stdin(Stdio::null())
        .output()
    {
        Ok(o) => {
            let mut s = String::from_utf8_lossy(&o.stdout).to_string();
            let e = String::from_utf8_lossy(&o.stderr);
            if !e.trim().is_empty() {
                if !s.is_empty() && !s.ends_with('\n') {
                    s.push('\n');
                }
                s.push_str(&e);
            }
            (o.status.code().unwrap_or(-1), s)
        }
        Err(e) => (-1, format!("{}", e)),
    }
}

fn waydroid_exists() -> bool {
    Path::new(WAYDROID).exists()
}

fn container_up() -> bool {
    if !waydroid_exists() {
        return false;
    }
    // 注意：未启动会话时 `waydroid status` 不会输出 Container 行，不能据此判断；
    // 改为查询系统 D-Bus 上是否已注册 waydroid 容器服务名 id.waydro.Container
    let (rc, out) = sh("timeout 6 /usr/bin/dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.NameHasOwner string:id.waydro.Container 2>&1");
    if rc == 0 && out.contains("boolean true") {
        return true;
    }
    // 退路：systemd 服务处于 active 状态
    let (rc2, out2) = sh("timeout 6 systemctl is-active waydroid-container.service 2>/dev/null");
    rc2 == 0 && out2.trim() == "active"
}

fn session_running() -> bool {
    let (_, out) = sh(&format!("timeout 8 {} status 2>&1", WAYDROID));
    for line in out.lines() {
        let l = line.trim();
        if l.starts_with("Session:") && l.contains("RUNNING") && !l.contains("STOPPED") {
            return true;
        }
    }
    false
}

fn android_ready() -> bool {
    if !waydroid_exists() {
        return false;
    }
    let (_, out) = sh(&format!("timeout 5 {} shell -- getprop sys.boot_completed 2>/dev/null", WAYDROID));
    out.lines().any(|l| l.trim() == "1")
}

fn ensure_container() -> Result<(), String> {
    if !waydroid_exists() {
        return Err("系统未找到安卓运行环境（Waydroid），请检查系统是否完整安装".to_string());
    }
    if container_up() {
        return Ok(());
    }
    append_log("安卓容器未运行，尝试启动 waydroid-container.service");
    let _ = sh("timeout 20 systemctl start waydroid-container.service >> /var/log/qianyu/waydroid-container.log 2>&1");
    for _ in 0..20 {
        std::thread::sleep(Duration::from_millis(500));
        if container_up() {
            return Ok(());
        }
    }
    Err("无法启动安卓容器服务，请查看 /var/log/qianyu/waydroid-container.log".to_string())
}

fn spawn_session() {
    // 若已有会话进程则不重复启动（用 [w] 写法避免 pgrep 匹配到本命令自身的 sh 命令行）
    let (rc, _) = sh("pgrep -f '[w]aydroid session start' >/dev/null 2>&1");
    if rc == 0 {
        return;
    }
    let _ = fs::create_dir_all("/var/log/qianyu");
    let cmd = format!(
        "export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin; \
         export XDG_RUNTIME_DIR=\"${{XDG_RUNTIME_DIR:-/run/user/$(id -u)}}\"; \
         export WAYLAND_DISPLAY=\"${{WAYLAND_DISPLAY:-wayland-0}}\"; \
         nohup /usr/bin/waydroid session start >> /var/log/qianyu/waydroid-session.log 2>&1 &"
    );
    append_log("启动安卓会话：waydroid session start");
    let _ = Command::new("/bin/sh")
        .arg("-c")
        .arg(&cmd)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
}

/// 确保安卓环境已启动并完成开机（首次启动可能需要 1~2 分钟）
fn ensure_session<F: Fn(i32, &str)>(cb: &F) -> Result<(), String> {
    ensure_container()?;
    if android_ready() {
        return Ok(());
    }
    cb(4, "正在启动安卓环境…");
    if !session_running() {
        spawn_session();
    }
    let t0 = Instant::now();
    let timeout = Duration::from_secs(240);
    let mut last_spawn = Instant::now();
    loop {
        if android_ready() {
            // 等待安卓桌面与包管理服务完全就绪
            std::thread::sleep(Duration::from_secs(2));
            append_log(&format!("安卓环境已就绪（耗时 {} 秒）", t0.elapsed().as_secs()));
            return Ok(());
        }
        if t0.elapsed() >= timeout {
            return Err("安卓环境启动超时，请查看日志 /var/log/qianyu/waydroid-session.log".to_string());
        }
        // 若会话进程意外退出，隔 15 秒补拉一次
        if !session_running() && last_spawn.elapsed() > Duration::from_secs(15) {
            spawn_session();
            last_spawn = Instant::now();
        }
        let secs = t0.elapsed().as_secs_f64();
        let pct = (4.0 + (secs / 90.0) * 84.0).min(88.0) as i32;
        let msg = if t0.elapsed() < Duration::from_secs(20) {
            "正在启动安卓环境…"
        } else {
            "正在启动安卓环境（首次启动约需 1~2 分钟，请稍候）…"
        };
        cb(pct, msg);
        std::thread::sleep(Duration::from_millis(1500));
    }
}

fn install_to_android(pkg: &str, apk: &Path) -> Result<(), String> {
    let cmd = format!("timeout 240 {} app install {} 2>&1", WAYDROID, q(&apk.to_string_lossy()));
    append_log(&format!("安装到安卓系统：{}", cmd));
    let (rc, out) = sh(&cmd);
    append_log(&format!("waydroid app install 返回码={} 输出={}", rc, out.trim()));
    if rc != 0 {
        let short: String = out.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("未知错误").chars().take(80).collect();
        return Err(format!("安卓系统安装失败（返回码 {}）：{}", rc, short));
    }
    // 校验是否已安装
    for _ in 0..5 {
        let (_, list) = sh(&format!("timeout 10 {} shell -- pm list packages {} 2>/dev/null", WAYDROID, pkg));
        if list.lines().any(|l| l.trim() == format!("package:{}", pkg)) {
            return Ok(());
        }
        std::thread::sleep(Duration::from_millis(800));
    }
    Err("安装命令已执行，但安卓系统中未找到该应用，请重试".to_string())
}

/// 读取安卓 SurfaceFlinger 进程号（未运行时返回空串）
fn sf_pid() -> String {
    let (_, out) = sh(&format!("timeout 8 {} shell -- pidof surfaceflinger 2>/dev/null", WAYDROID));
    out.split(|c: char| !c.is_ascii_digit())
        .filter(|s| !s.is_empty())
        .last()
        .unwrap_or("")
        .to_string()
}

/// SurfaceFlinger 服务是否已注册并可响应
fn sf_service_ok() -> bool {
    let (_, out) = sh(&format!("timeout 8 {} shell -u 2000 -- service check SurfaceFlinger 2>&1", WAYDROID));
    let low = out.to_lowercase();
    if low.contains("not found") {
        return false;
    }
    if low.contains("found") {
        return true;
    }
    // 退路：读取 SurfaceFlinger 延迟信息
    let (_, out2) = sh(&format!("timeout 8 {} shell -u 2000 -- dumpsys SurfaceFlinger --latency 2>&1", WAYDROID));
    let low2 = out2.to_lowercase();
    !out2.trim().is_empty() && !low2.contains("not found") && !low2.contains("can't find service")
}

/// 等待 SurfaceFlinger 稳定：同一进程号持续 6 秒且服务可响应
fn wait_sf_stable(max_secs: u64) -> bool {
    let t0 = Instant::now();
    let mut pid = String::new();
    let mut since: Option<Instant> = None;
    while t0.elapsed() < Duration::from_secs(max_secs) {
        let p = sf_pid();
        if p.is_empty() || !sf_service_ok() {
            pid.clear();
            since = None;
        } else if p != pid {
            pid = p;
            since = Some(Instant::now());
        } else if let Some(st) = since {
            if st.elapsed() >= Duration::from_secs(6) {
                return true;
            }
        }
        std::thread::sleep(Duration::from_secs(1));
    }
    false
}

/// 强制重启安卓显示合成服务（HWC），init 会同时重启 surfaceflinger 并释放旧客户端
fn reset_hwc() {
    append_log("自动修复：重启安卓显示合成服务（HWC）");
    let cmd = format!(
        "timeout 15 {} shell -- sh -c 'kill -9 $(pidof android.hardware.graphics.composer@2.1-service)' 2>&1",
        WAYDROID
    );
    let (_, out) = sh(&cmd);
    if !out.trim().is_empty() {
        append_log(&format!("HWC 重启输出={}", out.trim()));
    }
    std::thread::sleep(Duration::from_secs(2));
}

/// 在安卓系统内启动应用 Activity（先解析入口组件，失败时退回 monkey）
fn start_activity(pkg: &str) -> bool {
    // 注意：Waydroid 中 uid 0 执行 am/cmd 会被安卓权限机制静默拒绝（返回 255 且无输出），
    // 必须使用 shell 用户（uid 2000）执行。
    let resolve_cmd = format!(
        "timeout 20 {} shell -u 2000 -- cmd package resolve-activity --brief {} 2>&1",
        WAYDROID, pkg
    );
    let (_, rout) = sh(&resolve_cmd);
    let mut comp = String::new();
    for line in rout.lines().rev() {
        let l = line.trim();
        if l.contains('/') && !l.contains(' ') && !l.starts_with("priority") {
            comp = l.to_string();
            break;
        }
    }
    let mut started = false;
    if !comp.is_empty() {
        let start_cmd = format!("timeout 30 {} shell -u 2000 -- am start -n {} 2>&1", WAYDROID, comp);
        append_log(&format!("启动安卓应用：{}", start_cmd));
        let (rc, out) = sh(&start_cmd);
        append_log(&format!("am start 返回码={} 输出={}", rc, out.trim()));
        let low = out.to_lowercase();
        started = rc == 0
            && !low.contains("error")
            && !low.contains("exception")
            && !low.contains("does not exist")
            && (out.contains("Starting:") || out.contains("Activity:") || out.contains("Warning: Activity not started"));
        if !started {
            append_log("am start 未成功，改用 monkey 方式启动");
        }
    }
    if !started {
        // 退化方案：monkey 启动桌面入口
        let monkey_cmd = format!(
            "timeout 30 {} shell -u 2000 -- monkey -p {} -c android.intent.category.LAUNCHER 1 2>&1",
            WAYDROID, pkg
        );
        let (_, mout) = sh(&monkey_cmd);
        append_log(&format!("monkey 输出={}", mout.trim()));
        if mout.contains("Events injected") {
            started = true;
        }
    }
    started
}

/// 通知 Waydroid 会话把应用显示为桌面窗口（设置 waydroid.active_apps 并唤起平台窗口）
fn request_window(pkg: &str) -> (i32, String) {
    let win_cmd = format!("timeout 30 {} app launch {} 2>&1", WAYDROID, pkg);
    append_log(&format!("请求显示安卓窗口：{}", win_cmd));
    let (wrc, wout) = sh(&win_cmd);
    append_log(&format!("waydroid app launch 返回码={} 输出={}", wrc, wout.trim()));
    (wrc, wout)
}

fn launch_pkg(pkg: &str) -> Result<(), String> {
    if !waydroid_exists() {
        return Err("系统未找到安卓运行环境（Waydroid）".to_string());
    }
    let sf_before = sf_pid();
    let started = start_activity(pkg);
    let (wrc, wout) = request_window(pkg);
    if !started && wrc != 0 {
        let short: String = wout.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("未知错误").chars().take(80).collect();
        return Err(format!("启动应用失败：{}", short));
    }
    // 应用首次渲染会触发显示配置切换；个别环境下可能引发安卓图形服务崩溃，
    // 这里在启动后做一次健康检查，必要时自动重启 HWC/SurfaceFlinger 并重新拉起。
    std::thread::sleep(Duration::from_millis(2500));
    let sf_after = sf_pid();
    let crashed = sf_after.is_empty()
        || !sf_service_ok()
        || (!sf_before.is_empty() && sf_after != sf_before);
    if crashed {
        append_log(&format!(
            "检测到安卓图形服务异常（启动前 SF={}，启动后 SF={}），开始自动修复",
            sf_before, sf_after
        ));
        let mut stable = wait_sf_stable(10);
        if !stable {
            reset_hwc();
            stable = wait_sf_stable(30);
        }
        if stable {
            // 等待 system_server 重新连接 SurfaceFlinger，并让旧窗口状态清理完成
            std::thread::sleep(Duration::from_secs(8));
            // 重置 active_apps，确保 Waydroid 宿主重新创建应用窗口
            let _ = sh(&format!("timeout 10 {} shell -- setprop waydroid.active_apps Waydroid 2>&1", WAYDROID));
            std::thread::sleep(Duration::from_millis(800));
            let _ = start_activity(pkg);
            let _ = request_window(pkg);
            std::thread::sleep(Duration::from_secs(3));
            // 若图形服务再次异常，再修复一次并拉起
            if sf_pid().is_empty() || !sf_service_ok() {
                reset_hwc();
                if wait_sf_stable(30) {
                    std::thread::sleep(Duration::from_secs(8));
                    let _ = start_activity(pkg);
                    let _ = request_window(pkg);
                }
            }
        } else {
            append_log("自动修复未能恢复安卓图形服务，请稍后重试或查看日志");
        }
    }
    Ok(())
}

fn remove_from_android(pkg: &str) -> Result<(), String> {
    if !waydroid_exists() {
        return Err("系统未找到安卓运行环境（Waydroid）".to_string());
    }
    // 返回 Some(true)=仍在，Some(false)=已不存在，None=服务暂不可用无法判断
    let installed = |pkg: &str| -> Option<bool> {
        for _ in 0..3 {
            let (_, list) = sh(&format!(
                "timeout 10 {} shell -u 2000 -- pm list packages {} 2>&1",
                WAYDROID, pkg
            ));
            let low = list.to_lowercase();
            if low.contains("can't find service") || low.contains("exception") || low.contains("error") {
                std::thread::sleep(Duration::from_secs(2));
                continue;
            }
            return Some(list.lines().any(|l| l.trim() == format!("package:{}", pkg)));
        }
        None
    };
    // 优先使用 shell 用户（uid 2000）：uid 0 在 Waydroid 安卓内调用包管理服务会被 AppOps 拒绝
    let tries: Vec<String> = vec![
        format!("timeout 40 {} shell -u 2000 -- pm uninstall {} 2>&1", WAYDROID, pkg),
        format!("timeout 40 {} shell -u 2000 -- pm uninstall --user 0 {} 2>&1", WAYDROID, pkg),
        format!("timeout 40 {} shell -- pm uninstall {} 2>&1", WAYDROID, pkg),
        format!("timeout 40 {} shell -- cmd package uninstall {} 2>&1", WAYDROID, pkg),
        format!("timeout 40 {} app remove {} 2>&1", WAYDROID, pkg),
    ];
    let mut last_out = String::new();
    for cmd in tries {
        append_log(&format!("从安卓系统卸载：{}", cmd));
        let (rc, out) = sh(&cmd);
        append_log(&format!("返回码={} 输出={}", rc, out.trim()));
        let success = rc == 0 && out.to_lowercase().contains("success");
        last_out = out;
        if success || installed(pkg) == Some(false) {
            return Ok(());
        }
    }
    let short: String = last_out.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("未知错误").chars().take(80).collect();
    Err(format!("安卓系统卸载失败：{}", short))
}

// ───────────────────────────── 安装 / 启动 / 卸载 ─────────────────────────────

fn write_shortcut(slug: &str, name: &str) {
    let d = desk_dir();
    let _ = fs::create_dir_all(&d);
    let txt = format!(
        "# qianyu 桌面快捷方式（由 qianyu-apk 安装器创建）\nslug={}\nname={}\ncmd=/usr/bin/qianyu-apk --launch {}\nuninstall=/usr/bin/qianyu-apk --uninstall {}\nicon=apk\n",
        slug, name, slug, slug
    );
    let _ = fs::write(d.join(format!("{}.conf", slug)), txt);
}

fn install_apk<F: Fn(i32, &str)>(apk: &Path, cb: F) -> Result<String, String> {
    cb(3, "正在读取应用信息…");
    let info = read_apk_info(apk)?;
    if !waydroid_exists() {
        return Err("系统未找到安卓运行环境（Waydroid），请检查系统是否完整安装".to_string());
    }
    let existed = find_slug_by_pkg(&info.package);
    let slug = match existed {
        Some(s) => s,
        None => unique_slug(&info.package),
    };
    let dir = apps_dir().join(&slug);
    cb(8, "正在创建应用目录…");
    fs::create_dir_all(&dir).map_err(|e| format!("创建应用目录失败：{}", e))?;
    let apk_dst = dir.join("app.apk");
    cb(12, "正在复制安装包…");
    if let Err(e) = fs::copy(apk, &apk_dst) {
        return Err(format!("复制安装包失败：{}", e));
    }
    let meta = format!(
        "# qianyu-apk 应用信息\nslug={}\nname={}\npackage={}\nversion={}\nversion_code={}\nperms={}\nsource={}\ninstalled_at={}\n",
        slug,
        info.name,
        info.package,
        info.version,
        info.version_code,
        info.perms.join(","),
        info.path,
        unix_now()
    );
    let _ = fs::write(dir.join("meta.conf"), meta);

    cb(18, "正在准备安卓环境…");
    ensure_session(&|pct, msg| {
        // 将环境启动进度映射到 18~72
        let mapped = 18 + pct * 61 / 100;
        cb(mapped.clamp(18, 72), msg);
    })?;

    cb(74, "正在安装应用到安卓系统（大文件需要稍候）…");
    install_to_android(&info.package, &apk_dst)?;

    cb(90, "正在创建桌面快捷方式…");
    write_shortcut(&slug, &info.name);

    cb(95, "正在启动应用…");
    launch_pkg(&info.package)?;

    append_log(&format!("安装安卓应用：{}（{}，版本 {}）", info.name, info.package, info.version));
    cb(100, "安装完成");
    Ok(format!("{} 安装完成，已创建桌面快捷方式并启动运行", info.name))
}

fn cmd_launch(slug: &str) -> Result<(), String> {
    let s = slug.trim();
    if s.is_empty() || s.contains('/') || s.contains("..") {
        return Err("应用标识无效".to_string());
    }
    let Some(meta) = read_meta(s) else {
        return Err(format!("未找到已安装的安卓应用：{}", s));
    };
    ensure_session(&|_, _| {})?;
    launch_pkg(&meta.package)
}

fn cmd_uninstall(slug: &str) -> Result<String, String> {
    let s = slug.trim();
    if s.is_empty() || s.contains('/') || s.contains("..") {
        return Err("应用标识无效".to_string());
    }
    let meta = read_meta(s);
    let mut removed_any = false;
    if let Some(m) = &meta {
        // 尽力在安卓系统内卸载（环境未启动时最多等待约 20 秒）
        let mut removed_in_android = false;
        if waydroid_exists() {
            let okc = ensure_container().is_ok();
            if okc {
                if android_ready() {
                    removed_in_android = remove_from_android(&m.package).is_ok();
                } else {
                    if !session_running() {
                        spawn_session();
                    }
                    let t0 = Instant::now();
                    while t0.elapsed() < Duration::from_secs(25) {
                        if android_ready() {
                            removed_in_android = remove_from_android(&m.package).is_ok();
                            break;
                        }
                        std::thread::sleep(Duration::from_millis(1500));
                    }
                }
            }
        }
        if !removed_in_android {
            append_log(&format!("卸载 {}：安卓环境未就绪或应用不存在，仅清理本地数据", m.package));
        }
        removed_any = true;
    }
    let dir = apps_dir().join(s);
    let conf = desk_dir().join(format!("{}.conf", s));
    if dir.is_dir() {
        if let Err(e) = fs::remove_dir_all(&dir) {
            return Err(format!("删除应用文件失败：{}", e));
        }
        removed_any = true;
    }
    if conf.is_file() {
        let _ = fs::remove_file(&conf);
        removed_any = true;
    }
    if !removed_any {
        return Err(format!("未找到已安装的应用：{}", s));
    }
    append_log(&format!("卸载安卓应用：{}", s));
    Ok(format!("已卸载：{}（应用与桌面快捷方式已清理）", meta.map(|m| m.name).unwrap_or_else(|| s.to_string())))
}

// ───────────────────────────── 权限管理 ─────────────────────────────

#[derive(Clone, Default)]
struct PermItem {
    perm: String,
    label: String,
    desc: String,
    granted: bool,
}

fn load_granted(pkg: &str) -> Result<Vec<String>, String> {
    let cmd = format!("timeout 15 {} shell -- dumpsys package {} 2>/dev/null", WAYDROID, pkg);
    let (_, out) = sh(&cmd);
    if out.trim().is_empty() {
        return Err("无法读取应用的权限信息，请确认安卓环境正常运行".to_string());
    }
    let mut g = Vec::new();
    for line in out.lines() {
        if let Some(pos) = line.find(": granted=") {
            let perm = line[..pos].trim();
            let val = &line[pos + ": granted=".len()..];
            if val.starts_with("true") && !g.iter().any(|x| x == perm) {
                g.push(perm.to_string());
            }
        }
    }
    Ok(g)
}

fn perm_items_for(meta: &Meta) -> Result<Vec<PermItem>, String> {
    let granted = load_granted(&meta.package)?;
    let list = declared_dangerous(&meta.perms);
    Ok(list
        .into_iter()
        .map(|(perm, label, desc)| PermItem {
            perm: perm.to_string(),
            label: label.to_string(),
            desc: desc.to_string(),
            granted: granted.iter().any(|p| p == perm),
        })
        .collect())
}

fn set_permission(pkg: &str, perm: &str, grant: bool) -> Result<(), String> {
    let op = if grant { "grant" } else { "revoke" };
    let cmd = format!("timeout 15 {} shell -- pm {} {} {} 2>&1", WAYDROID, op, pkg, perm);
    append_log(&format!("设置权限：{}", cmd));
    let (rc, out) = sh(&cmd);
    append_log(&format!("返回码={} 输出={}", rc, out.trim()));
    let low = out.to_lowercase();
    if rc != 0 || low.contains("exception") || low.contains("error") || low.contains("not a changeable") || low.contains("has not requested") {
        let short: String = out.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("系统拒绝该操作").chars().take(90).collect();
        return Err(format!("设置失败：{}", short));
    }
    Ok(())
}

// ───────────────────────────── 图形界面（安装器） ─────────────────────────────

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

unsafe fn draw_apk_icon(cr: *mut c_void, x: f64, y: f64, s: f64) {
    let r = s * 0.30;
    grad_rrect(cr, x, y, s, s, r, 0xBFF3DE, 0x62C9A2);
    let p = s / 64.0;
    // 机器人头部
    let bx = x + 20.0 * p;
    let by = y + 21.0 * p;
    fill_rrect(cr, bx, by, 24.0 * p, 23.0 * p, 8.0 * p, hx(0xFFFFFF, 0.98));
    // 眼睛
    fill_circle(cr, x + 27.5 * p, y + 32.0 * p, 2.3 * p, hx(0x2F9E7A, 0.98));
    fill_circle(cr, x + 36.5 * p, y + 32.0 * p, 2.3 * p, hx(0x2F9E7A, 0.98));
    // 天线
    line(cr, x + 32.0 * p, y + 21.0 * p, x + 32.0 * p, y + 16.0 * p, hx(0xFFFFFF, 0.95), 2.0 * p);
    fill_circle(cr, x + 32.0 * p, y + 14.5 * p, 2.2 * p, hx(0xFFFFFF, 0.98));
    // 身体小横条
    fill_rrect(cr, x + 23.0 * p, y + 46.0 * p, 18.0 * p, 5.0 * p, 2.5 * p, hx(0xFFFFFF, 0.9));
}

unsafe fn draw_button(cr: *mut c_void, x: f64, y: f64, w: f64, h: f64, label: &str, hover: bool, primary: bool, disabled: bool) {
    let bg = if disabled {
        hx(0xE6EFEB, 1.0)
    } else if primary {
        if hover { hx(0x8ADFC0, 1.0) } else { hx(0x6FCFA8, 1.0) }
    } else if hover {
        hx(0xEFFBF5, 1.0)
    } else {
        hx(0xFFFFFF, 0.92)
    };
    let r = h / 2.0;
    fill_rrect(cr, x, y, w, h, r, bg);
    if !primary && !disabled {
        stroke_rrect(cr, x, y, w, h, r, hx(0xCDEBDE, 1.0), 1.0);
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
    info: ApkInfo,
    state: u8, // 0 确认 1 安装中 2 成功 3 失败
    prog: Prog,
    hover: u8,
}

const NOTES: [&str; 5] = [
    "本应用将由 qianyu 内置的安卓运行环境（Waydroid）安装与运行。",
    "点击「安装并运行」后会自动完成：",
    "· 启动安卓环境（首次启动约需 1~2 分钟，之后几秒即可）",
    "· 安装应用到安卓系统并在桌面创建快捷方式",
    "· 自动打开应用；之后可在桌面右键快捷方式选择「权限管理」「卸载」「属性」",
];

unsafe fn draw(cr: *mut c_void, w: i32, h: i32, v: &View, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 顶部信息卡
    fill_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(0xF0FCF6, 1.0));
    stroke_rrect(cr, 22.0, 64.0, wf - 44.0, 104.0, 20.0, hx(0xCFEFE0, 0.9), 1.0);
    let ic_x = 44.0;
    let ic_y = 76.0;
    fill_circle(cr, ic_x + 38.0, ic_y + 40.0, 42.0, hx(0xDFF7EB, 0.9));
    draw_apk_icon(cr, ic_x + 12.0, ic_y + 14.0, 52.0);

    let name = if v.info.name.is_empty() {
        "安卓应用".to_string()
    } else {
        v.info.name.clone()
    };
    save(cr);
    clip_rect(cr, 148.0, 76.0, wf - 190.0, 34.0);
    text_l(cr, &name, 148.0, 92.0, "Noto Sans CJK SC Bold 18px", hx(INK, 1.0));
    restore(cr);
    save(cr);
    clip_rect(cr, 148.0, 106.0, wf - 190.0, 24.0);
    let meta = format!("安卓应用 · {} · 版本 {}", v.info.package, v.info.version);
    text_l(cr, &meta, 148.0, 120.0, "Noto Sans CJK SC 12px", hx(INK2, 0.95));
    restore(cr);
    save(cr);
    clip_rect(cr, 148.0, 128.0, wf - 190.0, 24.0);
    let line3 = format!("安装包大小 {} · 安卓环境：qianyu 内置", size_text(v.info.size));
    text_l(cr, &line3, 148.0, 142.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.85));
    restore(cr);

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
        fill_rrect(cr, bar_x, bar_y, bar_w, 14.0, 7.0, hx(0xE6F3ED, 1.0));
        let frac = (v.prog.pct.clamp(0, 100) as f64) / 100.0;
        if frac > 0.0 {
            let fw = (bar_w * frac).max(14.0);
            grad_rrect(cr, bar_x, bar_y, fw, 14.0, 7.0, 0xBFF3DE, 0x62C9A2);
        }
        let pct_txt = format!("{}%", v.prog.pct.clamp(0, 100));
        text_r(cr, &pct_txt, wf - 34.0, bar_y - 16.0, "Noto Sans CJK SC Bold 12px", hx(INK2, 0.95));
        text_l(cr, &v.prog.msg, bar_x, bar_y - 16.0, "Noto Sans CJK SC 12px", hx(INK, 0.9));
    }

    let tip_y = hf - 112.0;
    match v.state {
        2 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xE2F7EC, 1.0));
            text_l(cr, "安装完成，应用正在启动，请稍候…", bar_x + 16.0, tip_y + 3.0, "Noto Sans CJK SC Medium 12px", hx(0x2A8768, 0.98));
        }
        3 => {
            fill_rrect(cr, bar_x, tip_y - 12.0, bar_w, 30.0, 15.0, hx(0xFFE1E8, 1.0));
            save(cr);
            clip_rect(cr, bar_x + 12.0, tip_y - 12.0, bar_w - 24.0, 30.0);
            text_l(
                cr,
                &format!("安装失败：{}", v.prog.detail.replace('\n', " ")),
                bar_x + 16.0,
                tip_y + 3.0,
                "Noto Sans CJK SC Medium 12px",
                hx(0xC2456E, 0.98),
            );
            restore(cr);
        }
        0 => {
            let tip = format!("将安装为桌面快捷方式「{}」，可随时右键卸载或管理权限。", name);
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

// ───────────────────────────── 图形界面（权限管理） ─────────────────────────────

const PERM_W: i32 = 560;
const PERM_H: i32 = 620;
const ROW_H: f64 = 54.0;

#[derive(Clone, Default)]
struct PermState {
    loading: bool,
    items: Vec<PermItem>,
    err: String,
    note: String,
    note_ok: bool,
    busy_perm: String,
}

struct PView {
    meta: Meta,
    st: PermState,
    hover_row: i32,
    hover_done: bool,
}

fn row_rect(i: usize, w: i32) -> (f64, f64, f64, f64) {
    let wf = w as f64;
    (34.0, 178.0 + 12.0 + i as f64 * ROW_H, wf - 68.0, ROW_H - 6.0)
}

fn perm_done_rect(w: i32, h: i32) -> (f64, f64, f64, f64) {
    (w as f64 - 34.0 - 118.0, h as f64 - 58.0, 118.0, 40.0)
}

fn toggle_rect(i: usize, w: i32) -> (f64, f64, f64, f64) {
    let (rx, ry, rw, rh) = row_rect(i, w);
    (rx + rw - 62.0, ry + (rh - 26.0) / 2.0, 46.0, 26.0)
}

unsafe fn draw_perm_toggle(cr: *mut c_void, x: f64, y: f64, on: bool, hover: bool, busy: bool) {
    let w = 46.0;
    let h = 26.0;
    let track = if busy {
        hx(0xE3EEE8, 1.0)
    } else if on {
        if hover { hx(0x8ADFC0, 1.0) } else { hx(0x6FCFA8, 1.0) }
    } else if hover {
        hx(0xD9D2D7, 1.0)
    } else {
        hx(0xE4DCE2, 1.0)
    };
    fill_rrect(cr, x, y, w, h, h / 2.0, track);
    let kx = if on { x + w - h / 2.0 } else { x + h / 2.0 };
    fill_circle(cr, kx, y + h / 2.0, 10.0, hx(0xFFFFFF, 0.99));
}

unsafe fn draw_perm(cr: *mut c_void, w: i32, h: i32, v: &PView, ts: &TitleState) {
    let wf = w as f64;
    let hf = h as f64;
    fill_bg(cr, w, h, hx(BG, 1.0));
    draw_titlebar(cr, w, ts, false, BG);

    // 顶部应用卡
    fill_rrect(cr, 22.0, 62.0, wf - 44.0, 92.0, 20.0, hx(0xF0FCF6, 1.0));
    stroke_rrect(cr, 22.0, 62.0, wf - 44.0, 92.0, 20.0, hx(0xCFEFE0, 0.9), 1.0);
    fill_circle(cr, 66.0, 108.0, 30.0, hx(0xDFF7EB, 0.95));
    draw_apk_icon(cr, 42.0, 86.0, 44.0);
    save(cr);
    clip_rect(cr, 110.0, 72.0, wf - 150.0, 30.0);
    text_l(cr, &v.meta.name, 110.0, 88.0, "Noto Sans CJK SC Bold 17px", hx(INK, 1.0));
    restore(cr);
    save(cr);
    clip_rect(cr, 110.0, 104.0, wf - 150.0, 24.0);
    text_l(cr, &format!("包名：{}", v.meta.package), 110.0, 116.0, "Noto Sans CJK SC 11.5px", hx(INK2, 0.95));
    restore(cr);
    text_l(cr, "开启或关闭该应用可以使用的敏感权限", 110.0, 136.0, "Noto Sans CJK SC 11px", hx(INK2, 0.85));

    // 列表卡片
    let list_y = 170.0;
    let list_h = hf - list_y - 108.0;
    fill_rrect(cr, 22.0, list_y, wf - 44.0, list_h, 20.0, hx(0xFFFFFF, 0.94));
    stroke_rrect(cr, 22.0, list_y, wf - 44.0, list_h, 20.0, hx(0xE6EEF7, 1.0), 1.0);

    if v.st.loading {
        fill_circle(cr, wf / 2.0, list_y + list_h / 2.0 - 14.0, 18.0, hx(0xDFF7EB, 0.95));
        text_c(cr, "…", wf / 2.0, list_y + list_h / 2.0 - 14.0, "Noto Sans CJK SC Bold 16px", hx(0x2F9E7A, 0.98));
        text_c(cr, "正在读取权限信息…", wf / 2.0, list_y + list_h / 2.0 + 24.0, "Noto Sans CJK SC Medium 12.5px", hx(INK2, 0.95));
    } else if !v.st.err.is_empty() {
        text_c(cr, "权限信息读取失败", wf / 2.0, list_y + list_h / 2.0 - 16.0, "Noto Sans CJK SC Bold 13px", hx(0xC2456E, 0.98));
        save(cr);
        clip_rect(cr, 34.0, list_y + 20.0, wf - 68.0, list_h - 40.0);
        let lines = wrap_lines(cr, &v.st.err, "Noto Sans CJK SC 11.5px", wf - 68.0);
        let mut yy = list_y + list_h / 2.0 + 12.0;
        for l in lines.iter().take(3) {
            text_c(cr, l, wf / 2.0, yy, "Noto Sans CJK SC 11.5px", hx(INK2, 0.9));
            yy += 20.0;
        }
        restore(cr);
    } else if v.st.items.is_empty() {
        fill_circle(cr, wf / 2.0, list_y + list_h / 2.0 - 18.0, 22.0, hx(0xDFF7EB, 0.95));
        text_c(cr, "✓", wf / 2.0, list_y + list_h / 2.0 - 18.0, "Noto Sans CJK SC Bold 16px", hx(0x2F9E7A, 0.98));
        text_c(cr, "该应用未申请相机、麦克风、位置等敏感权限", wf / 2.0, list_y + list_h / 2.0 + 22.0, "Noto Sans CJK SC Medium 12.5px", hx(INK, 0.86));
        text_c(cr, "无需额外设置，可直接使用", wf / 2.0, list_y + list_h / 2.0 + 44.0, "Noto Sans CJK SC 11px", hx(INK2, 0.8));
    } else {
        for (i, it) in v.st.items.iter().enumerate() {
            let (rx, ry, rw, rh) = row_rect(i, w);
            if ry + rh > list_y + list_h - 6.0 {
                break;
            }
            let hover = v.hover_row == i as i32;
            let busy = v.st.busy_perm == it.perm;
            if hover {
                fill_rrect(cr, rx, ry, rw, rh, 14.0, hx(0xF2FBF7, 1.0));
            }
            let dot = if it.granted { 0x6FCFA8 } else { 0xC9C0CA };
            fill_circle(cr, rx + 20.0, ry + rh / 2.0, 5.0, hx(dot, 0.95));
            text_l(cr, &it.label, rx + 36.0, ry + rh / 2.0 - 9.0, "Noto Sans CJK SC Medium 13.5px", hx(INK, 0.96));
            text_l(cr, &if busy { "正在设置…".to_string() } else { it.desc.clone() }, rx + 36.0, ry + rh / 2.0 + 11.0, "Noto Sans CJK SC 10.5px", hx(INK2, 0.85));
            let (tx, ty, _, _) = toggle_rect(i, w);
            draw_perm_toggle(cr, tx, ty, it.granted, hover, busy);
            if i + 1 < v.st.items.len() && (ry + rh + 6.0) < list_y + list_h - 6.0 {
                line(cr, rx + 16.0, ry + rh + 2.0, rx + rw - 16.0, ry + rh + 2.0, hx(0xEEF3F0, 1.0), 1.0);
            }
        }
    }

    // 底部提示
    let status_y = hf - 78.0;
    if !v.st.note.is_empty() {
        let col = if v.st.note_ok { hx(0x2A8768, 0.98) } else { hx(0xC2456E, 0.98) };
        save(cr);
        clip_rect(cr, 34.0, status_y - 12.0, wf - 34.0 - 34.0 - 130.0, 28.0);
        text_l(cr, &v.st.note, 34.0, status_y, "Noto Sans CJK SC Medium 11.5px", col);
        restore(cr);
    } else if !v.st.loading && v.st.err.is_empty() && !v.st.items.is_empty() {
        let on = v.st.items.iter().filter(|x| x.granted).count();
        let txt = format!("已授权 {} 项，共 {} 项 · 点击右侧开关即可更改", on, v.st.items.len());
        text_l(cr, &txt, 34.0, status_y, "Noto Sans CJK SC 11px", hx(INK2, 0.85));
    }

    // 完成按钮
    let (bx, by, bw, bh) = perm_done_rect(w, h);
    draw_button(cr, bx, by, bw, bh, "完成", v.hover_done, true, false);
}

// ───────────────────────────── 预览渲染 ─────────────────────────────

fn preview(dir: &str) -> i32 {
    let _ = fs::create_dir_all(dir);
    let info = ApkInfo {
        path: "/home/用户/下载/示例应用.apk".to_string(),
        file_stem: "示例应用".to_string(),
        package: "com.example.demo".to_string(),
        name: "示例应用".to_string(),
        version: "1.2.0".to_string(),
        version_code: "12".to_string(),
        perms: vec!["android.permission.CAMERA".to_string(), "android.permission.RECORD_AUDIO".to_string()],
        size: 2_359_134,
    };
    let states: [(u8, &str, i32, &str); 3] = [
        (0, "confirm", 0, ""),
        (1, "installing", 52, "正在启动安卓环境（首次启动约需 1~2 分钟，请稍候）…"),
        (2, "done", 100, "安装完成"),
    ];
    for (st, name, pct, msg) in states {
        let v = View {
            info: info.clone(),
            state: st,
            prog: Prog { pct, msg: msg.to_string(), done: st == 2, ok: st == 2, detail: String::new() },
            hover: if st == 0 { 1 } else { 0 },
        };
        unsafe {
            let surf = with_image(WIN_W, WIN_H, |cr, w, h| {
                let _ = h;
                let ts = TitleState {
                    title: "安卓应用安装器 — qianyu OS".to_string(),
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
    // 权限管理界面预览
    let pv = PView {
        meta: Meta {
            slug: "com_example_camera".to_string(),
            name: "示例相机".to_string(),
            package: "com.example.camera".to_string(),
            version: "2.0.1".to_string(),
            perms: vec!["android.permission.CAMERA".to_string()],
        },
        st: PermState {
            loading: false,
            items: vec![
                PermItem { perm: "android.permission.CAMERA".into(), label: "相机".into(), desc: "拍照与扫描二维码".into(), granted: true },
                PermItem { perm: "android.permission.RECORD_AUDIO".into(), label: "麦克风".into(), desc: "录音与语音输入".into(), granted: false },
                PermItem { perm: "android.permission.ACCESS_FINE_LOCATION".into(), label: "位置信息".into(), desc: "获取精确位置".into(), granted: false },
                PermItem { perm: "android.permission.READ_MEDIA_IMAGES".into(), label: "照片与视频".into(), desc: "读取相册中的图片和视频".into(), granted: true },
                PermItem { perm: "android.permission.READ_CONTACTS".into(), label: "通讯录".into(), desc: "读取联系人".into(), granted: false },
            ],
            err: String::new(),
            note: String::new(),
            note_ok: true,
            busy_perm: String::new(),
        },
        hover_row: 1,
        hover_done: false,
    };
    unsafe {
        let surf = with_image(PERM_W, PERM_H, |cr, w, h| {
            let ts = TitleState {
                title: "权限管理 — qianyu OS".to_string(),
                hover: None,
                maximized: false,
                focused: true,
                icon: "files",
            };
            draw_perm(cr, w, h, &pv, &ts);
        });
        write_png(surf, &format!("{}/permissions.png", dir));
    }
    println!("安装器预览已生成到 {}", dir);
    0
}

// ───────────────────────────── 权限管理窗口循环 ─────────────────────────────

fn run_permissions_gui(slug: &str) -> i32 {
    let Some(meta) = read_meta(slug) else {
        eprintln!("未找到已安装的安卓应用：{}", slug);
        let _ = Command::new("/usr/bin/qianyu-notice")
            .arg("无法打开权限管理")
            .arg(format!("未找到已安装的安卓应用：{}", slug))
            .arg("files")
            .stdin(Stdio::null())
            .spawn();
        return 1;
    };
    let mut win = match Window::create_app("权限管理 — qianyu OS", "qianyu-apk-perms", PERM_W, PERM_H, true, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-apk] 启动权限管理界面失败: {}", e);
            return 1;
        }
    };
    let shared = Arc::new(Mutex::new(PermState { loading: true, ..Default::default() }));
    // 后台：启动环境并读取权限
    {
        let sh = shared.clone();
        let meta = meta.clone();
        std::thread::spawn(move || {
            let r = (|| -> Result<Vec<PermItem>, String> {
                ensure_session(&|_, _| {})?;
                perm_items_for(&meta)
            })();
            if let Ok(mut g) = sh.lock() {
                g.loading = false;
                match r {
                    Ok(items) => {
                        g.items = items;
                        g.err.clear();
                    }
                    Err(e) => g.err = e,
                }
            }
        });
    }
    let mut view = PView { meta: meta.clone(), st: PermState { loading: true, ..Default::default() }, hover_row: -1, hover_done: false };
    let mut dirty = true;
    let mut last_sig = String::new();
    loop {
        if win.closed {
            break;
        }
        if let Ok(g) = shared.lock() {
            view.st = g.clone();
        }
        let sig = format!(
            "{}|{}|{}|{}|{}|{}",
            view.st.loading as u8,
            view.st.err,
            view.st.note,
            view.st.note_ok as u8,
            view.st.busy_perm,
            view.st.items.iter().map(|i| format!("{}:{}", i.perm, i.granted as u8)).collect::<String>()
        );
        if sig != last_sig {
            last_sig = sig;
            dirty = true;
        }
        if dirty {
            let ts = win.title_state();
            if win.render(|cr, w, h| unsafe { draw_perm(cr, w, h, &view, &ts) }) {
                dirty = false;
            }
        }
        let (cur_w, cur_h) = (win.width, win.height);
        for ev in win.pump(if view.st.loading || !view.st.busy_perm.is_empty() { 30 } else { 60 }) {
            match ev {
                Input::Close => win.close(),
                Input::Redraw | Input::Resize(_, _) => dirty = true,
                Input::PointerMotion { x, y } => {
                    let mut hr = -1i32;
                    for i in 0..view.st.items.len() {
                        let (rx, ry, rw, rh) = row_rect(i, cur_w);
                        if x >= rx && x <= rx + rw && y >= ry && y <= ry + rh {
                            hr = i as i32;
                            break;
                        }
                    }
                    let (dx, dy, dw, dh) = perm_done_rect(cur_w, cur_h);
                    let hd = x >= dx && x <= dx + dw && y >= dy && y <= dy + dh;
                    if hr != view.hover_row || hd != view.hover_done {
                        view.hover_row = hr;
                        view.hover_done = hd;
                        dirty = true;
                    }
                }
                Input::PointerLeave => {
                    if view.hover_row != -1 || view.hover_done {
                        view.hover_row = -1;
                        view.hover_done = false;
                        dirty = true;
                    }
                }
                Input::PointerButton { button, pressed, .. } => {
                    if pressed && button == 0x110 {
                        let (x, y) = (win.pointer_x, win.pointer_y);
                        let (dx, dy, dw, dh) = perm_done_rect(cur_w, cur_h);
                        if x >= dx && x <= dx + dw && y >= dy && y <= dy + dh {
                            win.close();
                        } else if view.st.err.is_empty() && view.st.busy_perm.is_empty() {
                            for i in 0..view.st.items.len() {
                                let (rx, ry, rw, rh) = row_rect(i, cur_w);
                                if x >= rx && x <= rx + rw && y >= ry && y <= ry + rh {
                                    let it = view.st.items[i].clone();
                                    let pkg = meta.package.clone();
                                    let perms = meta.perms.clone();
                                    let want = !it.granted;
                                    if let Ok(mut g) = shared.lock() {
                                        g.busy_perm = it.perm.clone();
                                        g.note.clear();
                                    }
                                    let sh = shared.clone();
                                    let label = it.label.clone();
                                    let perm = it.perm.clone();
                                    std::thread::spawn(move || {
                                        let mut ok = true;
                                        let msg;
                                        match set_permission(&pkg, &perm, want) {
                                            Ok(()) => {
                                                msg = format!("已{}「{}」权限", if want { "开启" } else { "关闭" }, label);
                                            }
                                            Err(e) => {
                                                ok = false;
                                                msg = e;
                                            }
                                        }
                                        let refreshed = perm_items_for(&Meta { package: pkg.clone(), perms, ..Default::default() });
                                        if let Ok(mut g) = sh.lock() {
                                            g.busy_perm.clear();
                                            g.note = msg;
                                            g.note_ok = ok;
                                            if let Ok(list) = refreshed {
                                                g.items = list;
                                            }
                                        }
                                    });
                                    dirty = true;
                                    break;
                                }
                            }
                        }
                    }
                }
                Input::Key(k) => {
                    if k.keysym == 0xff1b {
                        win.close();
                    }
                }
                _ => {}
            }
        }
    }
    0
}

// ───────────────────────────── 入口 ─────────────────────────────

fn usage_error(msg: &str, usage: &str) -> ! {
    eprintln!("{}", msg);
    eprintln!("用法：{}", usage);
    std::process::exit(2);
}

fn run_installer_gui(apk_path: &str) -> i32 {
    let info = match read_apk_info(Path::new(apk_path)) {
        Ok(i) => i,
        Err(e) => {
            let _ = Command::new("/usr/bin/qianyu-notice")
                .arg("无法打开安装包")
                .arg(e.clone())
                .arg("files")
                .stdin(Stdio::null())
                .spawn();
            eprintln!("[qianyu-apk] {}", e);
            return 1;
        }
    };
    let mut win = match Window::create_app("安卓应用安装器 — qianyu OS", "qianyu-apk", WIN_W, WIN_H, true, "files") {
        Ok(w) => w,
        Err(e) => {
            eprintln!("[qianyu-apk] 启动界面失败: {}", e);
            return 1;
        }
    };
    let mut view = View {
        info: info.clone(),
        state: 0,
        prog: Prog { pct: 0, msg: String::new(), done: false, ok: false, detail: String::new() },
        hover: 0,
    };
    let shared: Arc<Mutex<Prog>> = Arc::new(Mutex::new(Prog {
        pct: 0,
        msg: "准备安装…".to_string(),
        done: false,
        ok: false,
        detail: String::new(),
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
                                    view.prog = Prog { pct: 2, msg: "正在准备…".to_string(), done: false, ok: false, detail: String::new() };
                                    if let Ok(mut g) = shared.lock() {
                                        *g = view.prog.clone();
                                    }
                                    let sh = shared.clone();
                                    let path = PathBuf::from(&view.info.path);
                                    std::thread::spawn(move || {
                                        let r = install_apk(&path, |pct, msg| {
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
    0
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version" || a == "-v") {
        println!("qianyu-apk 1.0.0");
        return;
    }
    if args.get(1).map(|s| s == "--cli").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            usage_error("缺少安装包路径", "qianyu-apk --cli <文件.apk>");
        };
        let r = install_apk(Path::new(p), |pct, msg| {
            println!("PROGRESS={}|{}", pct, msg);
            let _ = std::io::Write::flush(&mut std::io::stdout());
        });
        match r {
            Ok(sum) => {
                println!("QIANYU_APK_OK|{}", sum);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("QIANYU_APK_FAIL|{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--launch").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            usage_error("缺少应用标识", "qianyu-apk --launch <标识>");
        };
        match cmd_launch(slug) {
            Ok(_) => std::process::exit(0),
            Err(e) => {
                eprintln!("启动失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--uninstall" || s == "-r").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            usage_error("缺少应用标识", "qianyu-apk --uninstall <标识>");
        };
        match cmd_uninstall(slug) {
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
    if args.get(1).map(|s| s == "--permissions").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            usage_error("缺少应用标识", "qianyu-apk --permissions <标识>");
        };
        std::process::exit(run_permissions_gui(slug));
    }
    if args.get(1).map(|s| s == "--info").unwrap_or(false) {
        let Some(p) = args.get(2) else {
            usage_error("缺少安装包路径", "qianyu-apk --info <文件.apk>");
        };
        match read_apk_info(Path::new(p)) {
            Ok(i) => {
                println!("name={}", i.name);
                println!("package={}", i.package);
                println!("version={}", i.version);
                println!("version_code={}", i.version_code);
                println!("perms={}", i.perms.join(","));
                println!("size={}", i.size);
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("读取失败：{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--perm-list").unwrap_or(false) {
        let Some(slug) = args.get(2) else {
            usage_error("缺少应用标识", "qianyu-apk --perm-list <标识>");
        };
        let Some(meta) = read_meta(slug) else {
            eprintln!("未找到已安装的安卓应用：{}", slug);
            std::process::exit(1);
        };
        if let Err(e) = ensure_session(&|_, _| {}) {
            eprintln!("{}", e);
            std::process::exit(1);
        }
        match perm_items_for(&meta) {
            Ok(items) => {
                for it in items {
                    println!("{}={} ({})", it.perm, if it.granted { 1 } else { 0 }, it.label);
                }
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--perm-set").unwrap_or(false) {
        if args.len() < 5 {
            usage_error("参数不足", "qianyu-apk --perm-set <标识> <权限名> <1|0>");
        }
        let (slug, perm, on) = (args[2].as_str(), args[3].as_str(), args[4] == "1");
        let Some(meta) = read_meta(slug) else {
            eprintln!("未找到已安装的安卓应用：{}", slug);
            std::process::exit(1);
        };
        if let Err(e) = ensure_session(&|_, _| {}) {
            eprintln!("{}", e);
            std::process::exit(1);
        }
        match set_permission(&meta.package, perm, on) {
            Ok(()) => {
                println!("OK");
                std::process::exit(0);
            }
            Err(e) => {
                eprintln!("{}", e);
                std::process::exit(1);
            }
        }
    }
    if args.get(1).map(|s| s == "--preview").unwrap_or(false) {
        let d = args.get(2).cloned().unwrap_or_else(|| "/tmp/qianyu-apk-preview".to_string());
        std::process::exit(preview(&d));
    }

    // 图形界面模式
    let apk_path = args.get(1).cloned().unwrap_or_default();
    if apk_path.is_empty() || apk_path.starts_with("--") {
        usage_error("缺少要安装的安卓应用安装包（.apk）", "qianyu-apk <文件.apk>");
    }
    std::process::exit(run_installer_gui(&apk_path));
}