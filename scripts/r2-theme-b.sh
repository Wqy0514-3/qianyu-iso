set -e
R=/root/qianyu-build/rootfs
L=$R/usr/share/plasma/look-and-feel/org.qianyu.win11
T=$R/usr/share/plymouth/themes/qianyu
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
mkdir -p $R/tmp/qa

# 1) logo 128
chroot $R rsvg-convert -w 128 -h 128 /usr/share/icons/hicolor/scalable/apps/qianyu.svg -o /tmp/qa/logo128.png

# 2) preview overlay svg (1024x640)
cat > $R/tmp/qa/overlay.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="640" viewBox="0 0 1024 640">
  <defs>
    <linearGradient id="kick" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#FFB6D3"/><stop offset="1" stop-color="#B98CEB"/>
    </linearGradient>
    <filter id="sh" x="-20%" y="-20%" width="140%" height="160%">
      <feDropShadow dx="0" dy="3" stdDeviation="6" flood-color="#B98CEB" flood-opacity="0.25"/>
    </filter>
  </defs>
  <!-- floating rounded panel -->
  <rect x="152" y="574" width="720" height="48" rx="24" fill="#FFFFFF" fill-opacity="0.86" stroke="#FFC2DA" stroke-width="1.5" filter="url(#sh)"/>
  <!-- kickoff -->
  <circle cx="188" cy="598" r="15" fill="url(#kick)"/>
  <circle cx="186" cy="596" r="5.5" fill="none" stroke="#FFFFFF" stroke-width="2.4"/>
  <path d="M190 600 L195 605" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>
  <!-- app icons -->
  <rect x="300" y="581" width="34" height="34" rx="10" fill="#FF9A4D"/>
  <circle cx="317" cy="598" r="8" fill="#FFE2B8"/>
  <rect x="368" y="581" width="34" height="34" rx="10" fill="#6EA8FF"/>
  <path d="M375 590 h20 v3 h-20 z M375 595 h20 v13 h-20 z" fill="#EAF3FF"/>
  <rect x="436" y="581" width="34" height="34" rx="10" fill="#4A4458"/>
  <text x="453" y="603" text-anchor="middle" font-family="Noto Sans Mono CJK SC" font-size="13" fill="#FFE6F2">&gt;_</text>
  <rect x="504" y="581" width="34" height="34" rx="10" fill="#A98BF0"/>
  <circle cx="521" cy="598" r="8" fill="#F1E9FF"/>
  <rect x="572" y="581" width="34" height="34" rx="10" fill="#F27BAA"/>
  <path d="M580 592 h18 v12 h-18 z M584 589 h10 v3 h-10 z" fill="#FFFFFF"/>
  <!-- clock -->
  <text x="812" y="603" text-anchor="end" font-family="Noto Sans CJK SC" font-weight="600" font-size="15" fill="#6A5A7A">20:26</text>
</svg>
EOF
chroot $R rsvg-convert /tmp/qa/overlay.svg -o /tmp/qa/overlay.png

# 3) compose with PIL
cat > $R/tmp/qa/compose.py <<'EOF'
from PIL import Image, ImageOps
wp = Image.open('/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png').convert('RGBA')
base = ImageOps.fit(wp, (1024, 640), method=Image.LANCZOS)
ov = Image.open('/tmp/qa/overlay.png').convert('RGBA')
base.alpha_composite(ov)
out = base.convert('RGB')
out.save('/tmp/qa/preview.png', optimize=True)
out.save('/tmp/qa/fullscreenpreview.jpg', quality=90, optimize=True)
print('preview done', out.size)
EOF
chroot $R python3 /tmp/qa/compose.py
cp -f $R/tmp/qa/preview.png $L/contents/previews/preview.png
cp -f $R/tmp/qa/fullscreenpreview.jpg $L/contents/previews/fullscreenpreview.jpg
cp -f $R/tmp/qa/preview.png /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/vm/shots/theme-preview.png

# 4) plymouth banner & dot
cat > $R/tmp/qa/banner.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="760" height="330" viewBox="0 0 760 330">
  <image x="316" y="6" width="128" height="128" xlink:href="/tmp/qa/logo128.png"/>
  <text x="380" y="196" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="700" font-size="60" fill="#D6457F">qianyu 1.1 LTS</text>
  <text x="380" y="244" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="400" font-size="24" fill="#9A7AA8">蒙阴乾羽网络科技有限公司  ·  qy69.cn</text>
  <text x="380" y="292" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="400" font-size="20" fill="#C08CB8">正在启动，请稍候…</text>
</svg>
EOF
cat > $R/tmp/qa/dot.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
  <circle cx="12" cy="12" r="7" fill="#E86396"/>
</svg>
EOF
chroot $R rsvg-convert /tmp/qa/banner.svg -o /tmp/qa/banner.png
chroot $R rsvg-convert /tmp/qa/dot.svg -o /tmp/qa/dot.png
cp -f $R/tmp/qa/banner.png $T/banner.png
cp -f $R/tmp/qa/dot.png $T/dot.png
cp -f $R/tmp/qa/banner.png $OV/usr/share/plymouth/themes/qianyu/banner.png
cp -f $R/tmp/qa/dot.png $OV/usr/share/plymouth/themes/qianyu/dot.png
chroot $R rsvg-convert -w 760 /tmp/qa/banner.svg -o /dev/null 2>/dev/null || true
cp -f $R/tmp/qa/banner.png /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/vm/shots/plymouth-banner.png

# 5) plymouth theme files
cat > $T/qianyu.plymouth <<'EOF'
[Plymouth Theme]
Name=qianyu 1.1 LTS
Description=qianyu 现代可爱简约启动画面：马卡龙粉紫背景 + 品牌横幅 + 呼吸圆点
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/qianyu
ScriptFile=/usr/share/plymouth/themes/qianyu/qianyu.script
EOF
sed -i '1s/.*/# qianyu 1.1 LTS Plymouth 启动画面（现代可爱简约：马卡龙粉紫背景 + 品牌横幅 + 三点呼吸动画）/' $T/qianyu.script
sed -i 's/^Window.SetBackgroundTopColor.*/Window.SetBackgroundTopColor(0.999, 0.976, 0.988);/' $T/qianyu.script
sed -i 's/^Window.SetBackgroundBottomColor.*/Window.SetBackgroundBottomColor(0.925, 0.902, 0.984);/' $T/qianyu.script
head -8 $T/qianyu.script
echo THEME_B_OK