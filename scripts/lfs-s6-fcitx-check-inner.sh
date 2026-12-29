#!/bin/bash
ldconfig 2>&1 | head -5
echo "== fcitx5 modules =="
ls /usr/lib/x86_64-linux-gnu/fcitx5 | tr '\n' ' '; echo
echo "== addons dir =="
ls /usr/lib/x86_64-linux-gnu/fcitx5/libexec 2>/dev/null | head
echo "== ldd fcitx5 =="
ldd /usr/bin/fcitx5 | grep "not found"
echo "== ldd all modules/addons/libs =="
{ ldd /usr/lib/x86_64-linux-gnu/libFcitx5*.so* /usr/lib/x86_64-linux-gnu/fcitx5/*.so /usr/lib/x86_64-linux-gnu/fcitx5/libexec/* /usr/lib/x86_64-linux-gnu/libime*.so* /usr/lib/x86_64-linux-gnu/libopencc*.so* /usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/immodules/*.so 2>/dev/null; } | awk '/not found/{print $1}' | sort -u
echo "== gtk immodules =="
ls /usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/immodules/ 2>&1
ls /usr/lib/gtk-3.0/3.0.0/immodules/ | tr '\n' ' '; echo
echo "== share =="
ls /usr/share/fcitx5 2>/dev/null | head; ls /usr/share/libime 2>/dev/null | head; ls /usr/share/ime* 2>/dev/null | head
echo "FCITX-CHECK-DONE"