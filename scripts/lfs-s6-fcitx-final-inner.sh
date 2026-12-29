#!/bin/bash
ldconfig 2>/dev/null
echo "== fcitx5 version =="
/usr/bin/fcitx5 --version 2>&1 | head -2
echo "== ldd missing =="
ldd /usr/bin/fcitx5 /usr/lib/x86_64-linux-gnu/fcitx5/*.so /usr/lib/x86_64-linux-gnu/fcitx5/libexec/* /usr/lib/gtk-3.0/3.0.0/immodules/im-fcitx5.so 2>/dev/null | awk '/not found/{print $1}' | sort -u
echo "== immodules cache =="
if [ -x /usr/bin/gtk-query-immodules-3.0 ]; then
  /usr/bin/gtk-query-immodules-3.0 > /usr/lib/gtk-3.0/3.0.0/immodules.cache 2>/tmp/imq.err; echo "rc=$?"; grep -c "fcitx" /usr/lib/gtk-3.0/3.0.0/immodules.cache; tail -3 /tmp/imq.err
else
  echo "NO gtk-query-immodules-3.0"
fi
echo "== pinyin data =="
ls /usr/share/libime/*.dict 2>/dev/null | head -3; ls /usr/share/fcitx5/pinyin/dictionaries 2>/dev/null | head -3
echo "FCITX-OK-DONE"