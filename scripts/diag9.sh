R=/root/qianyu-build/rootfs
L=$R/usr/share/plasma/look-and-feel/org.qianyu.win11
echo "== defaults =="
find $L/contents/defaults -type f | while read f; do echo "--- $f"; cat "$f"; echo; done
echo "== metadata =="
cat $L/metadata.desktop; echo; cat $L/metadata.json
echo "== layout js =="
cat $L/contents/layouts/org.kde.plasma.desktop-layout.js
echo "== kwinrc.append / kdeglobals.append =="
cat $R/etc/qianyu/templates/kwinrc.append; echo; cat $R/etc/qianyu/templates/kdeglobals.append
echo "== wallpaper metadata =="
cat $R/usr/share/wallpapers/qianyu/metadata.desktop; echo; cat $R/usr/share/wallpapers/qianyu/metadata.json
echo "== colors rest =="
sed -n '60,200p' $R/usr/share/color-schemes/qianyu.colors
echo "== fonts =="
ls $R/usr/share/fonts/truetype/ 2>/dev/null; ls $R/usr/share/fonts/opentype/ 2>/dev/null