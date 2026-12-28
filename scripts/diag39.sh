R=/root/qianyu-build/rootfs
L=$R/usr/share/plasma/look-and-feel/org.qianyu.win11
echo "== look-and-feel tree =="; find $L -type f | sed "s#$L/##"
echo "== metadata.desktop =="; cat $L/metadata.desktop
echo "== metadata.json =="; cat $L/metadata.json 2>/dev/null
echo "== contents/defaults =="; cat $L/contents/defaults
echo "== Splash.qml =="; cat $L/contents/splash/Splash.qml
echo "== kdeglobals (skel) =="; cat $R/etc/skel/.config/kdeglobals
echo "== kwinrc (skel) =="; cat $R/etc/skel/.config/kwinrc
echo "== templates =="; cat $R/etc/qianyu/templates/kdeglobals.append; echo ---; cat $R/etc/qianyu/templates/kwinrc.append