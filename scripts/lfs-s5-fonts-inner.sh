#!/bin/bash
# qianyu 阶段 5：安装中文字体与表情字体到系统，并刷新字体缓存
set -u
export PATH=/usr/bin:/usr/sbin
export LC_ALL=C
SRC=/sources/s5-fonts
DST=/usr/share/fonts
mkdir -p "$DST/noto-cjk" "$DST/noto-emoji" /etc/fonts/conf.d
for f in NotoSansCJK-Regular.ttc NotoSansCJKsc-Bold.otf NotoSansCJKsc-Medium.otf; do
  [ -f "$SRC/$f" ] && cp -f "$SRC/$f" "$DST/noto-cjk/$f"
done
[ -f "$SRC/NotoColorEmoji.ttf" ] && cp -f "$SRC/NotoColorEmoji.ttf" "$DST/noto-emoji/NotoColorEmoji.ttf"
chmod 644 "$DST"/noto-cjk/* "$DST"/noto-emoji/* 2>/dev/null

# 中文字体优先顺序：思源黑体 → 黑体；等宽中文走思源黑体
cat > /etc/fonts/local.conf <<'EOF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <dir>/usr/share/fonts/noto-cjk</dir>
  <dir>/usr/share/fonts/noto-emoji</dir>
  <alias>
    <family>sans-serif</family>
    <prefer><family>Noto Sans CJK SC</family><family>Noto Sans CJK SC Medium</family><family>Noto Sans CJK SC Bold</family></prefer>
  </alias>
  <alias>
    <family>serif</family>
    <prefer><family>Noto Sans CJK SC</family></prefer>
  </alias>
  <alias>
    <family>monospace</family>
    <prefer><family>Noto Sans Mono CJK SC</family><family>Noto Sans CJK SC</family></prefer>
  </alias>
  <alias>
    <family>emoji</family>
    <prefer><family>Noto Color Emoji</family></prefer>
  </alias>
  <selectfont>
    <acceptfont><pattern><patelt name="family"><string>Noto Color Emoji</string></patelt></pattern></acceptfont>
  </selectfont>
</fontconfig>
EOF

if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f -v >/tmp/fc-cache.log 2>&1 || fc-cache -f
  echo "== fc-list zh =="; fc-list :lang=zh family | sort -u | head -8
  echo "== fc-match =="; fc-match sans-serif; fc-match "sans-serif:lang=zh-cn"; fc-match monospace; fc-match emoji
else
  echo "WARN: fc-cache 不存在（fontconfig 未安装？）"
fi
echo "FONT-INSTALL-RC=$?"
ls -l "$DST/noto-cjk" "$DST/noto-emoji"