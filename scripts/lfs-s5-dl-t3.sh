#!/bin/bash
# qianyu 阶段5 批次T3（桌面合成器/绘图栈）源码下载：glib pcre2 cairo fribidi pango labwc
DST=/root/qianyu-lfs/sources/s5
LOG=/root/qianyu-lfs/logs/s5-dl-t3.log
mkdir -p "$DST"
: > "$LOG"
UA="Mozilla/5.0 (X11; Linux x86_64) qianyu/1.0"

get() { # pool-dir  grep-regex  outname  [tar-check]
  local dir="$1" pat="$2" out="$3" html="" f="" code
  if [ -s "$DST/$out" ] && tar -tf "$DST/$out" >/dev/null 2>&1; then echo "SKIP $out" >> "$LOG"; return 0; fi
  for i in 1 2 3 4 5; do
    code=$(curl -sL -A "$UA" --connect-timeout 15 -m 50 -o /tmp/pool_$$.html -w "%{http_code}" "https://deb.debian.org/debian/pool/main/$dir/")
    case "$code" in 200) html=$(cat /tmp/pool_$$.html); break;; esac
    sleep 3
  done
  f=$(printf '%s\n' "$html" | grep -oE "href=\"[^\"]+\"" | sed 's/href="//;s/"$//' | grep -E "$pat" | sort -V | tail -1)
  echo "pick[$out] <- $dir : ${f:-NONE}" >> "$LOG"
  [ -z "$f" ] && return 1
  for i in 1 2 3 4 5; do
    if curl -fL -A "$UA" --connect-timeout 20 -m 900 -o "$DST/$out.part" "https://deb.debian.org/debian/pool/main/$dir/$f" >> "$LOG" 2>&1; then
      if tar -tf "$DST/$out.part" >/dev/null 2>&1; then
        mv -f "$DST/$out.part" "$DST/$out"; echo "OK   $out $(stat -c %s "$DST/$out") top=$(tar -tf "$DST/$out" | head -1)" >> "$LOG"; return 0
      fi
    fi
    rm -f "$DST/$out.part"; sleep 3
  done
  echo "FAIL $out" >> "$LOG"; return 1
}
rm -f /tmp/pool_$$.html
get g/glib2.0 'glib2\.0_[0-9.]+\.orig\.tar\.xz' glib.tar.xz
get g/glib2.0 'glib2\.0_[0-9.]+\.orig\.tar\.xz' glib.tar.xz
get p/pcre2 'pcre2_[0-9.]+\.orig\.tar\.(bz2|xz|gz)' pcre2.tar.bz2
get c/cairo 'cairo_[0-9.]+\.orig\.tar\.(xz|gz)' cairo.tar.xz
get f/fribidi 'fribidi_[0-9.]+\.orig\.tar\.xz' fribidi.tar.xz
get p/pango1.0 'pango1\.0_[0-9.]+\.orig\.tar\.xz' pango.tar.xz
get l/labwc 'labwc_[0-9.]+\.orig\.tar\.(xz|gz)' labwc.tar.gz
ls -l "$DST" >> "$LOG"
echo "T3-DL-END" >> "$LOG"