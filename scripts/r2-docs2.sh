set -e
R=/root/qianyu-build/rootfs
D=$R/usr/share/qianyu/docs

# ---------- 1) MODULES.md / AGENT-GUIDE.md / manifest.json ----------
cat > $R/tmp/qa_manifest.py <<'PYEOF'
import json, pathlib, re
R = pathlib.Path('/')
D = R / 'usr/share/qianyu/docs'

# MODULES.md
p = D / 'MODULES.md'
t = p.read_text(encoding='utf-8')
t = t.replace('现代简约主题', '现代可爱简约主题').replace('（Win11 风格布局）', '（Win11 风格布局 · 马卡龙粉紫 · 可爱简约）')
t = re.sub(r'### 40-waydroid-apk\.sh —— APK（Waydroid）\n.*?\n\n',
           '### 40-waydroid-apk.sh —— APK（Waydroid）\nWaydroid 预装；系统内置离线安卓镜像（`/usr/share/waydroid-extra/images/system.img` + `vendor.img`，LineageOS 20 / Android 13 VANILLA），首次开机由 `qianyu-firstboot` 自动离线执行 `waydroid init`（`waydroid` 会自动识别预置镜像路径，无需联网下载）。`/etc/modules-load.d/qianyu-waydroid.conf` + `/etc/modprobe.d/qianyu-waydroid.conf` 开机加载 binder 模块；`qianyu apk init/install/status/launch` 管理，`waydroid-container.service` 已设为开机启用。\n\n',
           t, flags=re.S)
t = re.sub(r'### 50-desktop-theme\.sh —— 现代可爱简约主题\n.*?\n\n',
           '### 50-desktop-theme.sh —— 现代可爱简约主题\n- 主题包：`/usr/share/plasma/look-and-feel/org.qianyu.win11`（qianyu 现代可爱简约：马卡龙粉紫渐变 Splash、圆角窗口 BorderSize=Normal、悬浮圆角居中任务栏、玫瑰粉强调色）\n- 配色方案：`/usr/share/color-schemes/qianyu.colors`（粉色系可爱简约，`[KDE] contrast=4`，选中色 244,138,178）\n- 字体：Noto Sans CJK SC；图标：Breeze；窗口装饰：Breeze（圆角标题栏）\n- 模板：`/etc/qianyu/templates/kdeglobals.append`（外观）、`/etc/qianyu/templates/kwinrc.append`（窗口圆角/毛玻璃）\n- 壁纸：`/usr/share/wallpapers/qianyu/`（马卡龙粉紫云朵泡泡壁纸）\n- 开机画面：Plasma Splash `contents/splash/Splash.qml` + Plymouth 主题 `/usr/share/plymouth/themes/qianyu/`（已写入 casper initrd）；登录界面：SDDM `kubuntu` 主题 + qianyu 壁纸\n- 首次登录自动应用（`/etc/skel/.config/autostart/qianyu-firstlogin.desktop`），也可 `qianyu module apply 50-desktop-theme` 重新应用。\n\n',
           t, flags=re.S)
t = t.replace('文档位于 `/usr/share/qianyu/docs/`，`/etc/qianyu/AGENTS.md` 为 Agent 入口，`/etc/qianyu/manifest.json` 为机器可读清单。',
              '文档位于 `/usr/share/qianyu/docs/`：`SYSTEM.md`（系统介绍）、`TUTORIAL.md`（使用教程）、`MODULES.md`（模块说明）、`AGENT-GUIDE.md`（Agent 指南）、`manual.html`（中文图文手册，桌面“qianyu 系统手册”图标用浏览器打开）；`/etc/qianyu/AGENTS.md` 为 Agent 入口，`/etc/qianyu/manifest.json` 为机器可读清单。')
p.write_text(t, encoding='utf-8')

# AGENT-GUIDE.md
p = D / 'AGENT-GUIDE.md'
t = p.read_text(encoding='utf-8')
t = t.replace('Win11 风格桌面', '现代可爱简约桌面')
t = t.replace('| 系统介绍 | /usr/share/qianyu/docs/SYSTEM.md |', '| 系统介绍 | /usr/share/qianyu/docs/SYSTEM.md |\n| 中文图文手册(网页) | /usr/share/qianyu/docs/manual.html |')
t = t.replace('| 运行 apk | `qianyu apk init && qianyu apk install app.apk` |', '| 运行 apk | 镜像已内置、首次开机自动初始化；`qianyu apk status` / `qianyu apk install app.apk` / `qianyu apk launch` |')
t = t.replace('| 查看界面主题 | 主题包 `/usr/share/plasma/look-and-feel/org.qianyu.win11`，配色 `/usr/share/color-schemes/qianyu.colors` |',
              '| 查看界面主题 | 主题包 `/usr/share/plasma/look-and-feel/org.qianyu.win11`，配色 `/usr/share/color-schemes/qianyu.colors`，Plymouth `/usr/share/plymouth/themes/qianyu/` |\n| 排查火狐无法联网 | `resolvectl status`；`cat /etc/resolv.conf`（应为指向 ../run/systemd/resolve/stub-resolv.conf 的链接）；`ls /etc/systemd/resolved.conf.d/` |')
t = t.replace('- 桌面：KDE Plasma 5.27，默认会话 Plasma (X11)，主题包 org.qianyu.win11，界面语言 zh_CN。',
              '- 桌面：KDE Plasma 5.27，默认会话 Plasma (X11)，主题包 org.qianyu.win11（现代可爱简约），界面语言 zh_CN.UTF-8（locale-archive 已内置 zh_CN.UTF-8）。\n- 网络：NetworkManager + systemd-resolved，`/etc/resolv.conf` → `../run/systemd/resolve/stub-resolv.conf`；兜底 DNS 223.5.5.5 / 119.29.29.29。')
t = t.replace('- 中文输入法：Fcitx5 + Rime（luna_pinyin_simp）；Waydroid 通过嵌套 weston 在 X11 窗口中显示。',
              '- 中文输入法：Fcitx5 + Rime（luna_pinyin_simp），Ctrl+空格 切换；Waydroid 安卓镜像已内置，通过嵌套 weston 在 X11 窗口中显示。')
p.write_text(t, encoding='utf-8')

# manifest.json
m = json.loads((R / 'etc/qianyu/manifest.json').read_text(encoding='utf-8'))
m['version'] = '1.1'
m['edition'] = 'LTS'
m['desktop']['theme'] = 'org.qianyu.win11 (现代可爱简约：马卡龙粉紫 qianyu.colors、云朵泡泡壁纸、圆角窗口、悬浮圆角居中任务栏、玫瑰粉强调色)'
m['capabilities']['firefox']['network'] = 'DNS 由 NetworkManager + systemd-resolved 自动配置；/etc/resolv.conf → ../run/systemd/resolve/stub-resolv.conf；兜底 DNS 223.5.5.5 / 119.29.29.29'
m['capabilities']['apk'] = {
    'enabled': True, 'engine': 'Waydroid', 'builtin_image': 'LineageOS 20 (Android 13) VANILLA',
    'images': ['/usr/share/waydroid-extra/images/system.img', '/usr/share/waydroid-extra/images/vendor.img'],
    'auto_init': 'qianyu-firstboot.service 首次开机自动离线执行 waydroid init（无需联网）',
    'command': 'qianyu apk status; qianyu apk install <file.apk>; qianyu apk launch', 'kernel_module': 'binder_linux'}
m['capabilities']['input_method']['default'] = 'fcitx5+rime(luna_pinyin_simp)，开箱即用，Ctrl+空格 切换'
m['docs']['manual_html'] = '/usr/share/qianyu/docs/manual.html'
m['modules'] = [dict(x, description=x['description'].replace('Win11 风格桌面主题', '现代可爱简约桌面主题').replace('安卓 APK 运行环境', '安卓 APK 运行环境（内置离线镜像）')) for x in m['modules']]
(R / 'etc/qianyu/manifest.json').write_text(json.dumps(m, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('PATCH_DOCS_OK')
PYEOF
chroot $R python3 /tmp/qa_manifest.py

# ---------- 2) 中文图文手册 manual.html ----------
cp -f $R/usr/share/icons/hicolor/scalable/apps/qianyu.svg $D/qianyu-logo.svg
cat > $R/tmp/qa_manual.py <<'PYEOF'
import re, html, pathlib

DOCS = pathlib.Path('/usr/share/qianyu/docs')
docs = [
    ('system', '系统介绍', 'SYSTEM.md'),
    ('tutorial', '使用教程', 'TUTORIAL.md'),
    ('modules', '模块说明', 'MODULES.md'),
    ('agent', 'Agent 指南', 'AGENT-GUIDE.md'),
]

def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'`([^`]+)`', r'<code>\1</code>', t)
    t = re.sub(r'\*\*([^*]+)\*\*', r'<b>\1</b>', t)
    t = re.sub(r'(https?://[A-Za-z0-9_./\-?&=#%]+)', r'<a href="\1" target="_blank" rel="noopener">\1</a>', t)
    t = t.replace('&lt;br&gt;', '<br>')
    return t

def slug(txt):
    s = re.sub(r'[^0-9A-Za-z\u4e00-\u9fff]+', '-', txt).strip('-')
    return s[:48] or 'sec'

def convert(md):
    lines = md.splitlines()
    out, toc = [], []
    i = 0
    in_code = False
    code_buf = []
    while i < len(lines):
        ln = lines[i]
        if ln.strip().startswith('```'):
            if not in_code:
                in_code, code_buf = True, []
            else:
                in_code = False
                out.append('<pre><code>' + html.escape('\n'.join(code_buf)) + '</code></pre>')
            i += 1
            continue
        if in_code:
            code_buf.append(ln); i += 1; continue
        s = ln.strip()
        if not s:
            i += 1; continue
        m = re.match(r'^(#{1,4})\s+(.*)$', s)
        if m:
            lvl, txt = len(m.group(1)), m.group(2).strip()
            if lvl == 1:
                out.append('<h1>' + inline(txt) + '</h1>')
            elif lvl == 2:
                hid = slug(txt)
                toc.append((hid, txt))
                out.append(f'<h2 id="{hid}">{inline(txt)}</h2>')
            else:
                out.append(f'<h{lvl}>{inline(txt)}</h{lvl}>')
            i += 1; continue
        if s.startswith('> '):
            buf = [s[2:]]; i += 1
            while i < len(lines) and lines[i].strip().startswith('> '):
                buf.append(lines[i].strip()[2:]); i += 1
            out.append('<blockquote>' + inline(' '.join(buf)) + '</blockquote>')
            continue
        if s.startswith('|'):
            rows = []
            while i < len(lines) and lines[i].strip().startswith('|'):
                rows.append(lines[i].strip()); i += 1
            cells = [[c.strip() for c in r.strip('|').split('|')] for r in rows]
            cells = [c for c in cells if not all(re.fullmatch(r':?-{2,}:?', x.replace(' ', '')) for x in c)]
            h = '<div class="tablewrap"><table>'
            if cells:
                h += '<thead><tr>' + ''.join('<th>' + inline(c) + '</th>' for c in cells[0]) + '</tr></thead><tbody>'
                for r in cells[1:]:
                    h += '<tr>' + ''.join('<td>' + inline(c) + '</td>' for c in r) + '</tr>'
                h += '</tbody>'
            h += '</table></div>'
            out.append(h); continue
        if re.match(r'^\d+\.\s+', s):
            items = []
            while i < len(lines) and re.match(r'^\s*\d+\.\s+', lines[i]):
                items.append(re.sub(r'^\s*\d+\.\s+', '', lines[i]).strip()); i += 1
            out.append('<ol>' + ''.join('<li>' + inline(x) + '</li>' for x in items) + '</ol>')
            continue
        if s.startswith('- '):
            items = []
            while i < len(lines) and lines[i].strip().startswith('- '):
                items.append(lines[i].strip()[2:]); i += 1
            out.append('<ul>' + ''.join('<li>' + inline(x) + '</li>' for x in items) + '</ul>')
            continue
        buf = [s]; i += 1
        while i < len(lines):
            t = lines[i].strip()
            if (not t) or t.startswith('#') or t.startswith('```') or t.startswith('|') or t.startswith('- ') or t.startswith('> ') or re.match(r'^\d+\.\s', t):
                break
            buf.append(t); i += 1
        out.append('<p>' + inline(' '.join(buf)) + '</p>')
    return '\n'.join(out), toc

sections_html = []
nav_html = []
first = True
for sid, title, fname in docs:
    md = (DOCS / fname).read_text(encoding='utf-8')
    body, toc = convert(md)
    tid = []
    for hid, txt in toc:
        tid.append(f'<li><a href="#{sid}--{hid}" data-tablink="{sid}">{html.escape(txt)}</a></li>')
    nav_html.append(
        f'<div class="tocgroup" data-toc="{sid}"><div class="tocgroup-title">{title}</div><ul>{"".join(tid)}</ul></div>')
    # 为 h2 id 加前缀，避免多文档重名
    body = body.replace('id="', f'id="{sid}--')
    sections_html.append(
        f'<section class="doc{" active" if first else ""}" id="sec-{sid}" data-doc="{sid}">{body}'
        f'<p class="backtop"><a href="#top" data-tablink="{sid}">↑ 回到顶部</a></p></section>')
    first = False

tabs = ''.join(
    f'<button class="tab{" active" if k == 0 else ""}" data-tab="{sid}">{title}</button>'
    for k, (sid, title, _) in enumerate(docs))

page = f'''<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>qianyu 1.1 LTS 系统手册 · 蒙阴乾羽网络科技有限公司</title>
<style>
:root {{
  --pink:#E86396; --pink-deep:#D6457F; --pink-soft:#FFEAF4; --lav:#B98CEB;
  --ink:#3E364A; --ink-soft:#7E7092; --card:#FFFFFF; --bg:#FFF7FB; --line:#FFD6E8;
}}
* {{ box-sizing:border-box; }}
html {{ scroll-behavior:smooth; }}
body {{
  margin:0; color:var(--ink); background:linear-gradient(160deg,#FFF9FC 0%,#FFEAF4 45%,#EEE7FF 100%);
  background-attachment:fixed; font-family:"Noto Sans CJK SC","Noto Sans SC","WenQuanYi Micro Hei",sans-serif;
  font-size:15px; line-height:1.85;
}}
#top {{ position:absolute; top:0; }}
header.hero {{
  padding:34px 40px 26px; display:flex; align-items:center; gap:20px;
  background:linear-gradient(120deg,#FFD6E8 0%,#FFE3F0 45%,#E6DDFF 100%);
  border-bottom:1px solid var(--line);
}}
header.hero img {{ width:76px; height:76px; filter:drop-shadow(0 6px 10px rgba(185,140,235,.35)); }}
header.hero h1 {{ margin:0; font-size:30px; color:var(--pink-deep); letter-spacing:1px; }}
header.hero .sub {{ color:#8E7AA6; font-size:14px; margin-top:2px; }}
header.hero .badge {{
  margin-left:auto; background:rgba(255,255,255,.75); border:1px solid var(--line);
  color:var(--pink-deep); border-radius:999px; padding:6px 16px; font-size:13px; white-space:nowrap;
}}
.tabs {{ display:flex; gap:10px; flex-wrap:wrap; padding:16px 40px 0; }}
.tab {{
  border:1px solid var(--line); background:rgba(255,255,255,.7); color:#8E7AA6;
  padding:8px 22px; border-radius:999px; font-size:15px; cursor:pointer; transition:all .18s;
  font-family:inherit;
}}
.tab:hover {{ border-color:var(--pink); color:var(--pink-deep); }}
.tab.active {{ background:linear-gradient(120deg,#F27BAA,#B98CEB); color:#fff; border-color:transparent; box-shadow:0 6px 14px rgba(232,99,150,.30); }}
.layout {{ display:flex; gap:24px; padding:20px 40px 48px; align-items:flex-start; }}
aside.toc {{
  flex:0 0 250px; position:sticky; top:16px; max-height:calc(100vh - 32px); overflow:auto;
  background:rgba(255,255,255,.86); border:1px solid var(--line); border-radius:20px; padding:16px 14px;
  box-shadow:0 10px 26px rgba(232,99,150,.10);
}}
.tocgroup {{ display:none; }}
.tocgroup.show {{ display:block; }}
.tocgroup-title {{ font-weight:700; color:var(--pink-deep); margin:2px 6px 8px; font-size:15px; }}
aside.toc ul {{ list-style:none; margin:0; padding:0; }}
aside.toc li {{ margin:0; }}
aside.toc a {{
  display:block; padding:5px 10px; border-radius:10px; color:#6A5A7A; text-decoration:none; font-size:13.5px; line-height:1.5;
}}
aside.toc a:hover {{ background:var(--pink-soft); color:var(--pink-deep); }}
main {{ flex:1; min-width:0; }}
.doc {{
  display:none; background:var(--card); border:1px solid var(--line); border-radius:24px;
  padding:30px 38px 34px; box-shadow:0 14px 38px rgba(185,140,235,.14);
}}
.doc.active {{ display:block; }}
h1 {{ color:var(--pink-deep); font-size:27px; margin:0 0 14px; }}
h2 {{
  color:var(--pink-deep); font-size:20px; margin:34px 0 12px; padding:6px 14px;
  background:linear-gradient(90deg,#FFEAF4,rgba(255,234,244,0)); border-left:5px solid var(--pink);
  border-radius:8px; scroll-margin-top:16px;
}}
h3 {{ color:#A4518A; font-size:17px; margin:24px 0 8px; }}
h4 {{ color:#A4518A; font-size:15px; margin:18px 0 6px; }}
p {{ margin:8px 0 12px; }}
blockquote {{
  margin:10px 0 18px; padding:10px 16px; background:#FFF3F9; border:1px dashed var(--line);
  border-radius:12px; color:#8E7AA6;
}}
ul, ol {{ margin:6px 0 14px; padding-left:24px; }}
li {{ margin:4px 0; }}
code {{
  font-family:"Noto Sans Mono CJK SC","DejaVu Sans Mono",monospace; font-size:13px;
  background:#FFF0F6; color:#C23C77; padding:1.5px 6px; border-radius:6px; border:1px solid #FFDCEB;
  word-break:break-word;
}}
pre {{
  background:#3A2E46; color:#FFE9F3; border-radius:14px; padding:14px 18px; overflow:auto;
  border:1px solid #5A4A6E; box-shadow:inset 0 0 0 1px rgba(255,255,255,.04);
}}
pre code {{ background:transparent; border:0; padding:0; color:#FFE9F3; font-size:13px; }}
a {{ color:var(--pink-deep); }}
.tablewrap {{ overflow-x:auto; margin:10px 0 18px; border-radius:14px; border:1px solid var(--line); }}
table {{ border-collapse:collapse; width:100%; font-size:14px; }}
th {{ background:#FFEAF4; color:#A4518A; text-align:left; padding:9px 12px; border-bottom:1px solid var(--line); white-space:nowrap; }}
td {{ padding:8px 12px; border-bottom:1px solid #FFEFF6; vertical-align:top; }}
tbody tr:nth-child(even) td {{ background:#FFFBFD; }}
tbody tr:last-child td {{ border-bottom:0; }}
.backtop {{ text-align:right; margin-top:26px; }}
.backtop a {{ text-decoration:none; font-size:13px; background:#FFEAF4; padding:5px 14px; border-radius:999px; }}
footer {{
  text-align:center; color:#9A89AE; font-size:13px; padding:0 20px 34px;
}}
@media (max-width: 900px) {{
  .layout {{ flex-direction:column; padding:16px; }}
  aside.toc {{ position:static; width:100%; flex:none; max-height:none; }}
  header.hero {{ padding:22px 20px; flex-wrap:wrap; }}
  .tabs {{ padding:14px 20px 0; }}
  .doc {{ padding:20px 18px; }}
}}
</style>
</head>
<body>
<div id="top"></div>
<header class="hero">
  <img src="qianyu-logo.svg" alt="qianyu 标志">
  <div>
    <h1>qianyu 1.1 LTS 系统手册</h1>
    <div class="sub">蒙阴乾羽网络科技有限公司 · qy@qycn.cc · qy69.cn</div>
  </div>
  <div class="badge">现代可爱简约 · 全中文界面</div>
</header>
<nav class="tabs">{tabs}</nav>
<div class="layout">
  <aside class="toc">{''.join(nav_html)}</aside>
  <main>{''.join(sections_html)}</main>
</div>
<footer>qianyu 1.1 LTS · 基于 Ubuntu 24.04 LTS 与 Linux 内核 · 出品：蒙阴乾羽网络科技有限公司</footer>
<script>
(function () {{
  function show(id) {{
    document.querySelectorAll('.tab').forEach(function (b) {{ b.classList.toggle('active', b.dataset.tab === id); }});
    document.querySelectorAll('.doc').forEach(function (s) {{ s.classList.toggle('active', s.dataset.doc === id); }});
    document.querySelectorAll('.tocgroup').forEach(function (g) {{ g.classList.toggle('show', g.dataset.toc === id); }});
  }}
  document.querySelectorAll('.tab').forEach(function (b) {{
    b.addEventListener('click', function () {{ show(b.dataset.tab); window.scrollTo({{ top: 0, behavior: 'smooth' }}); }});
  }});
  document.querySelectorAll('a[data-tablink]').forEach(function (a) {{
    a.addEventListener('click', function () {{ show(a.dataset.tablink); }});
  }});
  show('system');
}})();
</script>
</body>
</html>
'''
(DOCS / 'manual.html').write_text(page, encoding='utf-8')
print('MANUAL_HTML_OK', len(page))
PYEOF
chroot $R python3 /tmp/qa_manual.py

cat > $R/usr/share/applications/qianyu-manual.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=qianyu 系统手册
Name[en]=qianyu Manual
Comment=阅读 qianyu 中文图文系统介绍与使用教程（蒙阴乾羽网络科技有限公司）
Exec=xdg-open /usr/share/qianyu/docs/manual.html
Icon=help-contents
Terminal=false
Categories=System;Documentation;
EOF
echo DOCS2_OK