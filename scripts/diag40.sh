R=/root/qianyu-build/rootfs
L=$R/usr/share/plasma/look-and-feel/org.qianyu.win11
echo "== qianyu.colors =="; cat $R/usr/share/color-schemes/qianyu.colors
echo "== layout js =="; cat $L/contents/layouts/org.kde.plasma.desktop-layout.js
echo "== splash svg =="; head -c 1200 $L/contents/splash/images/qianyu.svg; echo
echo "== plymouth =="; ls -la $R/usr/share/plymouth/themes/qianyu/; cat $R/usr/share/plymouth/themes/qianyu/qianyu.plymouth; echo ----; cat $R/usr/share/plymouth/themes/qianyu/qianyu.script
echo "== wallpaper metadata =="; cat $R/usr/share/wallpapers/qianyu/metadata.json; ls -la $R/usr/share/wallpapers/qianyu/contents/images/