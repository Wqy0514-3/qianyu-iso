R=/root/qianyu-build/rootfs
echo "== initializer.py =="; cat $R/usr/lib/waydroid/tools/actions/initializer.py 2>/dev/null | sed -n 1,200p
echo "== config.py defaults =="; sed -n 1,140p $R/usr/lib/waydroid/tools/config.py 2>/dev/null
echo "== base config =="; cat $R/etc/waydroid/waydroid.cfg 2>/dev/null | head -60; ls -la $R/etc/waydroid/ 2>/dev/null