R=/root/qianyu-build/rootfs
echo "== look-and-feel =="
ls $R/usr/share/plasma/look-and-feel/
find $R/usr/share/plasma/look-and-feel/org.qianyu.win11 -maxdepth 3 | head -40
echo "== desktoptheme =="
ls $R/usr/share/plasma/desktoptheme/
ls $R/usr/share/plasma/desktoptheme/org.qianyu.win11* 2>/dev/null | head -30
echo "== colorschemes =="
ls $R/usr/share/color-schemes/ | grep -i qianyu
echo "== wallpapers =="
find $R/usr/share/wallpapers/qianyu -maxdepth 4 | head -20
echo "== templates =="
ls -la $R/etc/qianyu/templates/
echo "== skel configs =="
for f in kdeglobals kwinrc mimeapps.list plasma-localerc; do echo "--- $f"; cat $R/etc/skel/.config/$f; echo; done
echo "== skel autostart =="
ls $R/etc/skel/.config/autostart/
echo "== theme colors file =="
sed -n '1,60p' $R/usr/share/color-schemes/qianyu.colors 2>/dev/null