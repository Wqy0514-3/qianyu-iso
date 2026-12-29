#!/bin/bash
S=/root/qianyu-lfs/sources/s5
rm -rf /tmp/optprobe && mkdir -p /tmp/optprobe && cd /tmp/optprobe || exit 1
for f in glib.tar.xz cairo.tar.xz fribidi.tar.xz pango.tar.xz labwc.tar.gz; do
  echo "######## $f"
  tar -xf "$S/$f"
done
for d in glib-* cairo-* fribidi-* pango-* labwc-*; do
  of=$(ls "$d"/meson.options "$d"/meson_options.txt 2>/dev/null | head -1)
  echo "#### $d ($of)"
  [ -n "$of" ] || continue
  /usr/bin/python3 - "$of" <<'PY'
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"option\(\s*'([^']+)'(.*?)\n\)", s, re.S):
    n,b=m.group(1),m.group(2)
    t=re.search(r"type\s*:\s*'([^']+)'",b)
    c=re.search(r"choices\s*:\s*\[(.*?)\]",b,re.S)
    dv=re.search(r"value\s*:\s*([^,\n]+)",b)
    print("  %-24s %-8s %-14s %s"%(n, t.group(1) if t else "?", (" ".join(c.group(1).split())[:60] if c else ""), ("default="+dv.group(1).strip()[:30] if dv else "")))
PY
done