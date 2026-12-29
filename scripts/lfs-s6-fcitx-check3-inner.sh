#!/bin/bash
ldconfig 2>/dev/null
missing() { ldd "$@" 2>/dev/null | awk '/not found/{print $1}' | sort -u; }
echo "== fcitx5 bin =="; ldd /usr/bin/fcitx5 | grep -c "not found"; missing /usr/bin/fcitx5
echo "== modules =="; missing /usr/lib/x86_64-linux-gnu/fcitx5/*.so /usr/lib/x86_64-linux-gnu/fcitx5/libexec/* 2>/dev/null
echo "== ime/opencc =="; missing /usr/lib/x86_64-linux-gnu/libime*.so* /usr/lib/x86_64-linux-gnu/libopencc*.so* /usr/lib/x86_64-linux-gnu/libFcitx5*.so*
echo "== gtk im module =="; ls -la /usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/immodules/; missing /usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/immodules/im-fcitx5.so
echo "== gtk immodules.cache =="; ls /usr/lib/gtk-3.0/3.0.0/ /usr/lib/x86_64-linux-gnu/gtk-3.0/3.0.0/ 2>&1 | head -20
echo "== fcitx5 --version =="; /usr/bin/fcitx5 --version 2>&1 | head -3
echo "== addons =="; ls /usr/share/fcitx5/addon | tr '\n' ' '; echo; ls /usr/share/fcitx5/inputmethod | tr '\n' ' '; echo
echo "FCITX-CHECK3-DONE"