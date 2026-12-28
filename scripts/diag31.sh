R=/root/qianyu-build/rootfs
ls -la $R/usr/bin/qianyu $R/usr/local/bin/ 2>/dev/null | head -30
find $R -maxdepth 4 -name 'qianyu' -type f 2>/dev/null
echo "== qianyu-apk.desktop =="; cat $R/usr/share/applications/qianyu-apk.desktop 2>/dev/null
echo "== qianyu-apk-install.desktop =="; cat $R/usr/share/applications/qianyu-apk-install.desktop 2>/dev/null