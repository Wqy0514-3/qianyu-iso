#!/bin/bash
# qianyu 1.1 R4：界面全面重构（现代可爱简约 · 马卡龙粉紫）
set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
ICONS=$R/usr/share/icons/hicolor/scalable/apps
mkdir -p "$ICONS" "$R/usr/share/icons/hicolor/256x256/apps"

# ---------- 1) 自定义桌面图标（马卡龙圆角方块）----------
cat > "$ICONS/qianyu-trash.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFD3E6"/><stop offset="1" stop-color="#F58FBF"/></linearGradient></defs>
<rect x="6" y="6" width="116" height="116" rx="30" fill="url(#g)"/>
<rect x="14" y="14" width="100" height="50" rx="22" fill="#FFFFFF" opacity="0.20"/>
<g fill="none" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">
<path d="M40 46h48"/><path d="M52 46v-6a6 6 0 0 1 6-6h12a6 6 0 0 1 6 6v6"/>
<path d="M45 46l4 40a8 8 0 0 0 8 7h14a8 8 0 0 0 8-7l4-40"/>
<path d="M57 58v24"/><path d="M71 58v24"/>
</g></svg>
EOF
cat > "$ICONS/qianyu-files.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#E6DAFF"/><stop offset="1" stop-color="#B49DF2"/></linearGradient></defs>
<rect x="6" y="6" width="116" height="116" rx="30" fill="url(#g)"/>
<rect x="14" y="14" width="100" height="50" rx="22" fill="#FFFFFF" opacity="0.20"/>
<path d="M28 46a8 8 0 0 1 8-8h18l9 9h25a8 8 0 0 1 8 8v33a8 8 0 0 1-8 8H36a8 8 0 0 1-8-8z" fill="#FFFFFF" opacity="0.96"/>
<path d="M28 58h72v30a8 8 0 0 1-8 8H36a8 8 0 0 1-8-8z" fill="#F7F2FF" opacity="0.9"/>
<circle cx="92" cy="34" r="5" fill="#FFFFFF" opacity="0.9"/>
</svg>
EOF
cat > "$ICONS/qianyu-terminal.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#D3F5E8"/><stop offset="1" stop-color="#8ADAC2"/></linearGradient></defs>
<rect x="6" y="6" width="116" height="116" rx="30" fill="url(#g)"/>
<rect x="14" y="14" width="100" height="50" rx="22" fill="#FFFFFF" opacity="0.20"/>
<rect x="28" y="34" width="72" height="60" rx="12" fill="#FFFFFF" opacity="0.96"/>
<circle cx="40" cy="46" r="3.5" fill="#F58FBF"/><circle cx="51" cy="46" r="3.5" fill="#F2C94C"/><circle cx="62" cy="46" r="3.5" fill="#8ADAC2"/>
<path d="M42 62l10 8-10 8" stroke="#3E8E77" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M60 80h18" stroke="#3E8E77" stroke-width="6" stroke-linecap="round"/>
</svg>
EOF
for n in qianyu-trash qianyu-files qianyu-terminal; do
  chroot "$R" rsvg-convert -w 256 -h 256 "/usr/share/icons/hicolor/scalable/apps/$n.svg" -o "/usr/share/icons/hicolor/256x256/apps/$n.png"
done
# 刷新图标缓存（若工具可用）
chroot "$R" gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true

# ---------- 2) 桌面图标目录中文化 + 新图标 ----------
if [ -d "$R/etc/skel/Desktop" ]; then mv "$R/etc/skel/Desktop" "$R/etc/skel/桌面"; fi
S=$R/etc/skel/桌面
sed -i 's/^Icon=user-trash$/Icon=qianyu-trash/' "$S/trash.desktop"
sed -i 's/^Icon=system-file-manager$/Icon=qianyu-files/' "$S/dolphin.desktop"
sed -i 's/^Icon=utilities-terminal$/Icon=qianyu-terminal/' "$S/terminal.desktop"
# 覆盖层同步
rm -rf "$OV/etc/skel/Desktop"
mkdir -p "$OV/etc/skel/桌面" "$OV/usr/share/icons/hicolor/scalable/apps" "$OV/usr/share/icons/hicolor/256x256/apps"
cp -f "$S"/*.desktop "$OV/etc/skel/桌面/"
for n in qianyu-trash qianyu-files qianyu-terminal; do
  cp -f "$ICONS/$n.svg" "$OV/usr/share/icons/hicolor/scalable/apps/$n.svg"
  cp -f "$R/usr/share/icons/hicolor/256x256/apps/$n.png" "$OV/usr/share/icons/hicolor/256x256/apps/$n.png"
done

# ---------- 3) 全局配色与 KDE 系统级配置 ----------
mkdir -p "$R/etc/skel/.local/share/color-schemes" "$R/etc/xdg"
cp -f "$R/usr/share/color-schemes/qianyu.colors" "$R/etc/skel/.local/share/color-schemes/qianyu.colors"
cat > "$R/etc/xdg/kdeglobals" <<'EOF'
[General]
ColorScheme=qianyu
font=Noto Sans CJK SC,10,-1,5,50,0,0,0,0,0
fixed=Noto Sans Mono CJK SC,10,-1,5,50,0,0,0,0,0
menuFont=Noto Sans CJK SC,10,-1,5,50,0,0,0,0,0
toolBarFont=Noto Sans CJK SC,10,-1,5,50,0,0,0,0,0
smallestReadableFont=Noto Sans CJK SC,8,-1,5,50,0,0,0,0,0

[KDE]
LookAndFeelPackage=org.qianyu.win11
SingleClick=false
widgetStyle=Breeze
contrast=4

[Icons]
Theme=breeze

[WM]
activeFont=Noto Sans CJK SC,10,-1,5,50,0,0,0,0,0
EOF
mkdir -p "$OV/etc/xdg" "$OV/etc/skel/.local/share/color-schemes"
cp -f "$R/etc/xdg/kdeglobals" "$OV/etc/xdg/kdeglobals"
cp -f "$R/usr/share/color-schemes/qianyu.colors" "$OV/etc/skel/.local/share/color-schemes/qianyu.colors"

# ---------- 4) Konsole 主题（粉紫奶油终端 + 配置）----------
KD=$R/etc/skel/.local/share/konsole
mkdir -p "$KD" "$R/etc/skel/.config"
cat > "$KD/qianyu.colorscheme" <<'EOF'
[Background]
Color=255,247,251
[BackgroundIntense]
Color=250,236,245
[BackgroundFaint]
Color=255,247,251
[Foreground]
Color=62,54,74
[ForegroundIntense]
Color=214,69,127
[ForegroundFaint]
Color=146,134,160
[Color0]
Color=62,54,74
[Color0Intense]
Color=110,98,126
[Color1]
Color=224,76,108
[Color1Intense]
Color=244,120,150
[Color2]
Color=62,166,120
[Color2Intense]
Color=110,205,160
[Color3]
Color=196,138,40
[Color3Intense]
Color=235,180,90
[Color4]
Color=96,120,220
[Color4Intense]
Color=140,160,245
[Color5]
Color=170,96,210
[Color5Intense]
Color=205,150,240
[Color6]
Color=46,150,170
[Color6Intense]
Color=100,200,215
[Color7]
Color=110,98,126
[Color7Intense]
Color=62,54,74
[General]
Description=qianyu 现代可爱简约
Opacity=1
Blur=false
EOF
cat > "$KD/qianyu.profile" <<'EOF'
[Appearance]
ColorScheme=qianyu
Font=Noto Sans Mono CJK SC,11,-1,5,50,0,0,0,0,0
AntiAliasFonts=true

[General]
Name=qianyu
Parent=FALLBACK/
EOF
cat > "$R/etc/skel/.config/konsolerc" <<'EOF'
[Desktop Entry]
DefaultProfile=qianyu.profile
EOF
mkdir -p "$OV/etc/skel/.local/share/konsole" "$OV/etc/skel/.config"
cp -f "$KD/qianyu.colorscheme" "$KD/qianyu.profile" "$OV/etc/skel/.local/share/konsole/"
cp -f "$R/etc/skel/.config/konsolerc" "$OV/etc/skel/.config/konsolerc"

# ---------- 5) GTK 应用（Firefox 等）跟随主题 ----------
mkdir -p "$R/etc/skel/.config/gtk-3.0" "$OV/etc/skel/.config/gtk-3.0"
cat > "$R/etc/skel/.config/gtk-3.0/settings.ini" <<'EOF'
[Settings]
gtk-font-name=Noto Sans CJK SC 10
gtk-icon-theme-name=breeze
gtk-theme-name=Breeze
gtk-application-prefer-dark-theme=false
gtk-xft-antialias=1
gtk-xft-hinting=1
gtk-xft-hintstyle=hintslight
gtk-xft-rgba=rgb
EOF
cp -f "$R/etc/skel/.config/gtk-3.0/settings.ini" "$OV/etc/skel/.config/gtk-3.0/settings.ini"

# ---------- 6) Firefox 粉紫主题（企业策略强制安装本地主题包）----------
rm -rf "$R/tmp/fftheme"; mkdir -p "$R/tmp/fftheme"
cat > "$R/tmp/fftheme/manifest.json" <<'EOF'
{
  "manifest_version": 2,
  "version": "1.1",
  "name": "qianyu 现代可爱简约",
  "description": "qianyu 系统默认粉紫马卡龙主题（蒙阴乾羽网络科技有限公司）",
  "applications": {
    "gecko": {
      "id": "qianyu-theme@qy69.cn",
      "strict_min_version": "115.0"
    }
  },
  "theme": {
    "colors": {
      "frame": "#ffd9ec",
      "frame_inactive": "#f8e7f1",
      "tab_background_text": "#5c5068",
      "tab_background_text_inactive": "#8d7f9b",
      "tab_selected": "#fff7fb",
      "tab_text": "#d6457f",
      "tab_line": "#e86396",
      "toolbar": "#fff3f9",
      "toolbar_text": "#3e364a",
      "toolbar_field": "#ffffff",
      "toolbar_field_text": "#3e364a",
      "toolbar_field_border": "#f3cfe0",
      "toolbar_field_focus": "#ffffff",
      "toolbar_field_border_focus": "#e86396",
      "toolbar_bottom_separator": "#f3cfe0",
      "toolbar_vertical_separator": "#f3d3e2",
      "button_background_hover": "#ffe3f0",
      "button_background_active": "#ffc9e0",
      "icons": "#d6457f",
      "icons_attention": "#e86396",
      "popup": "#fff7fb",
      "popup_text": "#3e364a",
      "popup_border": "#f3cfe0",
      "popup_highlight": "#ffd9ec",
      "popup_highlight_text": "#3e364a",
      "sidebar": "#fff3f9",
      "sidebar_text": "#3e364a",
      "sidebar_border": "#f3cfe0",
      "sidebar_highlight": "#ffd9ec",
      "sidebar_highlight_text": "#3e364a",
      "ntp_background": "#fff7fb",
      "ntp_text": "#3e364a",
      "ntp_card_background": "#ffffff",
      "ntp_card_background_text": "#3e364a",
      "tab_loading": "#e86396",
      "autocomplete_selected": "#ffd9ec",
      "autocomplete_selected_text": "#3e364a"
    },
    "properties": {
      "color_scheme": "auto",
      "content_color_scheme": "auto"
    }
  }
}
EOF
cat > "$R/tmp/ffxpi.py" <<'PYEOF'
import zipfile, pathlib, json
src = pathlib.Path('/tmp/fftheme')
out = pathlib.Path('/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi')
out.parent.mkdir(parents=True, exist_ok=True)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(src / 'manifest.json', 'manifest.json')
print('XPI_OK', out.stat().st_size)

# 更新 policies.json：加入企业级强制安装主题，下载目录修正为物理路径
pol = pathlib.Path('/etc/firefox/policies/policies.json')
d = json.loads(pol.read_text(encoding='utf-8'))
p = d['policies']
p['ExtensionSettings'] = {
    'qianyu-theme@qy69.cn': {
        'installation_mode': 'force_installed',
        'install_url': 'file:///usr/lib/firefox/distribution/extensions/qianyu-theme%40qy69.cn.xpi'
    }
}
prefs = p.get('Preferences', {})
prefs.pop('browser.download.dir', None)
p['Preferences'] = prefs
txt = json.dumps(d, ensure_ascii=False, indent=2) + '\n'
pol.write_text(txt, encoding='utf-8')
pathlib.Path('/usr/lib/firefox/distribution/policies.json').write_text(txt, encoding='utf-8')
print('POLICY_OK')
PYEOF
chroot "$R" python3 /tmp/ffxpi.py
rm -rf "$R/tmp/fftheme" "$R/tmp/ffxpi.py"
mkdir -p "$OV/usr/lib/firefox/distribution/extensions" "$OV/etc/firefox/policies"
cp -f "$R/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi" "$OV/usr/lib/firefox/distribution/extensions/"
cp -f "$R/etc/firefox/policies/policies.json" "$OV/etc/firefox/policies/policies.json"
cp -f "$R/usr/lib/firefox/distribution/policies.json" "$OV/usr/lib/firefox/distribution/policies.json"

# ---------- 7) 文档补充 ----------
cat > "$R/tmp/r4_docs.py" <<'PYEOF'
import pathlib
note = "\n## 1.1 界面主题（R4 · 现代可爱简约）\n- 桌面四个图标（回收站/文件管理器/终端/Firefox 浏览器）使用马卡龙圆角方块自定义图标，桌面目录为 `~/桌面`。\n- 全局配色 `qianyu`（马卡龙粉紫）同时写入 `/etc/xdg/kdeglobals` 与用户目录，窗口标题栏、菜单、选中高亮统一为粉色系。\n- 终端 Konsole 默认使用 `qianyu` 粉紫奶油配色与 11 号等宽中文字体（`~/.local/share/konsole/`）。\n- Firefox 默认使用企业策略强制安装的 `qianyu 现代可爱简约` 主题（`/usr/lib/firefox/distribution/extensions/qianyu-theme@qy69.cn.xpi`）。\n"
for name in ('SYSTEM.md', 'AGENT-GUIDE.md'):
    p = pathlib.Path('/usr/share/qianyu/docs') / name
    if p.exists():
        t = p.read_text(encoding='utf-8')
        if 'R4 · 现代可爱简约' not in t:
            p.write_text(t.rstrip() + '\n' + note, encoding='utf-8')
PYEOF
chroot "$R" python3 /tmp/r4_docs.py
rm -f "$R/tmp/r4_docs.py"
cp -f "$R/usr/share/qianyu/docs/SYSTEM.md" "$R/usr/share/qianyu/docs/AGENT-GUIDE.md" "$OV/usr/share/qianyu/docs/"
echo R4_THEME_OK