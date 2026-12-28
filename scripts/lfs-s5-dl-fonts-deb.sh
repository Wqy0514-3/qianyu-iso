#!/bin/bash
# 从 deb.debian.org 的 deb 包中提取 Noto CJK Regular 与彩色 emoji 字体
DST=/root/qianyu-lfs/sources/s5-fonts
TMP=/root/qianyu-lfs/sources/s5-fonts/.deb
mkdir -p "$DST" "$TMP"
getdeb() { # dir pkgname out
  local dir="$1" pkg="$2" out="$3" html="" deb="" code
  for i in 1 2 3 4 5; do
    code=$(curl -sL --connect-timeout 15 -m 60 -o /tmp/poolf.html -w "%{http_code}" "https://deb.debian.org/debian/pool/main/$dir/")
    case "$code" in 200) html=$(cat /tmp/poolf.html); break;; esac
    sleep 3
  done
  deb=$(printf '%s\n' "$html" | grep -oE "href=\"${pkg}_[^\"]+_all\.deb\"" | sed 's/href="//;s/"$//' | grep -v dbg | sort -V | tail -1)
  echo "deb[$pkg]: $deb"
  [ -z "$deb" ] && return 1
  curl -fL --retry 3 --connect-timeout 20 -m 600 -o "$TMP/$out" "https://deb.debian.org/debian/pool/main/$dir/$deb" && echo "OK $(stat -c %s "$TMP/$out")"
}
getdeb f/fonts-noto-cjk fonts-noto-cjk cjk.deb || exit 1
cd "$TMP" && rm -rf cjk && mkdir cjk && cd cjk && ar x ../cjk.deb && (tar -xf data.tar.* 2>/dev/null || tar -xf data.tar.xz)
find . -iname '*CJKsc-Regular*' -o -iname '*CJK-Regular*' | head
for f in $(find . -iname 'NotoSansCJKsc-Regular.otf' | head -1) $(find . -iname 'NotoColorEmoji*' | head -1); do :; done
R=$(find . -iname 'NotoSansCJKsc-Regular.otf' | head -1)
[ -n "$R" ] && cp -f "$R" "$DST/NotoSansCJKsc-Regular.otf" && ls -l "$DST/NotoSansCJKsc-Regular.otf"
cd .. && rm -rf cjk2 && mkdir cjk2 && cd cjk2
getdeb f/fonts-noto-color-emoji fonts-noto-color-emoji emoji.deb || exit 1
ar x ../emoji.deb && tar -xf data.tar.* 2>/dev/null
E=$(find . -iname 'NotoColorEmoji.ttf' | head -1)
[ -n "$E" ] && cp -f "$E" "$DST/NotoColorEmoji.ttf" && ls -l "$DST/NotoColorEmoji.ttf"
ls -l "$DST"