#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== installed package check =="
for p in firefox wine wine64 wine32 fcitx5 fcitx5-rime fcitx5-chinese-addons fcitx5-config-qt waydroid weston cage fonts-noto-cjk language-pack-kde-zh-hans; do
  v=$(grep -A1 "^Package: $p\$" "$R/var/lib/dpkg/status" | awk '/^Version/{print $2; exit}')
  printf "%-28s %s\n" "$p" "${v:-MISSING}"
done
echo "== files =="
ls "$R/usr/share/applications/" | grep -i 'firefox\|waydroid\|qianyu\|wine' | head -20
ls "$R/usr/lib/firefox/" 2>/dev/null | head -5
ls "$R/usr/lib/x86_64-linux-gnu/libweston-13/" 2>/dev/null
ls "$R/usr/share/wayland-sessions" 2>&1 | head -3
ls "$R/usr/bin/" | grep -E '^(firefox|wine|waydroid|fcitx5|weston|cage)$'
echo "== fcitx5 rime data =="
ls "$R/usr/share/rime-data/" 2>/dev/null | head -8
ls "$R/usr/share/fcitx5/inputmethod/" 2>/dev/null | head -10
echo "== look and feel =="
ls -la "$R/usr/share/plasma/look-and-feel/" | tail -4
cat "$R/usr/share/plasma/look-and-feel/org.qianyu.win11/contents/defaults" | head -12
echo "== branding =="
cat "$R/etc/calamares/branding/kubuntu/branding.desc"
echo "== sddm =="
cat "$R/usr/share/sddm/themes/kubuntu/theme.conf" | head -8
echo "== wp =="
ls -la "$R/usr/share/wallpapers/qianyu/contents/images/" 2>/dev/null
echo "== locale =="
cat "$R/etc/default/locale"
echo "== snap remnants =="
ls -d "$R/snap" "$R/var/lib/snapd" 2>&1
echo "== size =="
du -sh "$R" 2>/dev/null | tail -1