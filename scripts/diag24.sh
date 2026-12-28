R=/root/qianyu-build/rootfs
echo "== waydroid extra images =="; ls -la $R/usr/share/waydroid-extra/ $R/usr/share/waydroid-extra/images/ 2>/dev/null
echo "== waydroid version =="; chroot $R waydroid --version 2>&1 | head -2
echo "== waydroid init help =="; chroot $R waydroid init --help 2>&1 | head -30
echo "== images.py =="; sed -n 1,140p $R/usr/lib/waydroid/tools/helpers/images.py 2>/dev/null
echo "== container.py hints =="; grep -n "waydroid.cfg\|config" $R/usr/lib/waydroid/tools/helpers/container.py 2>/dev/null | head -20