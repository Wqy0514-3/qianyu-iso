R=/root/qianyu-build/rootfs
echo "== qianyu cli =="; cat $R/usr/local/bin/qianyu 2>/dev/null | head -120
echo "== waydroid ui =="; cat $R/usr/bin/qianyu-waydroid-ui 2>/dev/null | head -80
echo "== desktop entries with waydroid/apk =="; grep -rln "waydroid\|apk" $R/usr/share/applications/ $R/etc/skel/.local/share/applications/ 2>/dev/null