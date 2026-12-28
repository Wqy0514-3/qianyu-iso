#!/bin/bash
# qianyu 阶段 5 字体下载：思源黑体(Noto Sans CJK SC) Regular/Bold/Medium + 彩色表情
DST=/root/qianyu-lfs/sources/s5-fonts
LOG=/root/qianyu-lfs/logs/s5-dl-fonts.log
mkdir -p "$DST" "$(dirname "$LOG")"
: > "$LOG"
log() { echo "[$(date +%T)] $*" | tee -a "$LOG"; }
fetch() {
  local name="$1"; shift
  local out="$DST/$name"
  if [ -s "$out" ] && [ "$(stat -c %s "$out")" -gt 1000000 ]; then log "SKIP  $name"; return 0; fi
  local url
  for url in "$@"; do
    log "GET   $name <- $url"
    if curl -fL --retry 2 --connect-timeout 20 -m 900 -o "$out.part" "$url" >> "$LOG" 2>&1 && [ -s "$out.part" ]; then
      mv -f "$out.part" "$out"; log "OK    $name ($(stat -c %s "$out") bytes)"; return 0
    fi
    rm -f "$out.part"
  done
  log "MISS  $name"; return 1
}
f=0
fetch NotoSansCJKsc-Regular.otf \
  https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Regular.otf \
  https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Regular.otf || f=$((f+1))
fetch NotoSansCJKsc-Bold.otf \
  https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Bold.otf \
  https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Bold.otf || f=$((f+1))
fetch NotoSansCJKsc-Medium.otf \
  https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Medium.otf \
  https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Medium.otf || f=$((f+1))
fetch NotoColorEmoji.ttf \
  https://github.com/googlefonts/noto-emoji/raw/main/fonts/NotoColorEmoji.ttf \
  https://cdn.jsdelivr.net/gh/googlefonts/noto-emoji@main/fonts/NotoColorEmoji.ttf || f=$((f+1))
log "字体下载完成，失败 $f 项"
ls -l "$DST" | tee -a "$LOG"