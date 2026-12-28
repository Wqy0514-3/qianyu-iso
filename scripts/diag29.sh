R=/root/qianyu-build/rootfs
echo "== 40-waydroid-apk.sh =="; cat $R/etc/qianyu/modules/40-waydroid-apk.sh
echo "== qianyu apk impl =="; grep -rn "apk" $R/usr/local/bin/qianyu 2>/dev/null | head -40; ls $R/usr/local/bin/ | head -30