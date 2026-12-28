R=/root/qianyu-build/rootfs
echo "== locale =="
cat $R/etc/default/locale 2>/dev/null; echo ---; cat $R/etc/locale.conf 2>/dev/null; echo ---; cat $R/etc/environment 2>/dev/null | head -20
echo "== environment.d =="
ls -la $R/etc/environment.d/ 2>/dev/null; for f in $R/etc/environment.d/*; do echo "--- $f"; cat "$f"; done
echo "== skel .config =="
ls -la $R/etc/skel/.config/ 2>/dev/null
echo "== plasma-localerc =="
cat $R/etc/skel/.config/plasma-localerc 2>/dev/null; echo ---; cat $R/home/*/.config/plasma-localerc 2>/dev/null
echo "== home dirs =="
ls -la $R/home/ 2>/dev/null
echo "== lang packages =="
chroot $R dpkg -l 2>/dev/null | grep -Ei 'kde-l10n|language-pack|konsole|fcitx|waydroid|plasma-workspace|kinfocenter|systemsettings' | awk '{print $2, $3}'
echo "== zh_CN LC_MESSAGES count =="
ls $R/usr/share/locale/zh_CN/LC_MESSAGES 2>/dev/null | wc -l
echo "== zh_CN sample =="
ls $R/usr/share/locale/zh_CN/LC_MESSAGES 2>/dev/null | head -60
echo "== konsole mo =="
ls -la $R/usr/share/locale/zh_CN/LC_MESSAGES/konsole* $R/usr/share/locale/zh_CN/LC_MESSAGES/kwin* $R/usr/share/locale/zh_CN/LC_MESSAGES/dolphin* 2>&1
echo "== locale dirs =="
ls $R/usr/share/locale/ | head -30
echo "== fcitx =="
ls -la $R/etc/skel/.config/fcitx5 2>/dev/null; ls -la $R/etc/skel/.local/share/fcitx5 2>/dev/null | head
cat $R/etc/xdg/autostart/qianyu-fcitx5.desktop 2>/dev/null
ls $R/etc/xdg/autostart/ | grep -i -E 'fcitx|ime'
echo "== firstlogin =="
cat $R/usr/lib/qianyu/qianyu-firstlogin.sh 2>/dev/null | head -120