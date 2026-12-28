echo "== waydroid download status =="; cat /root/qianyu-build/wd-img/dl_status.txt 2>/dev/null; ls -la /root/qianyu-build/wd-img/ 2>/dev/null
echo "== unzip present? =="; which unzip zip 7z bsdtar 2>/dev/null
echo "== rootfs waydroid dir =="; ls -la /root/qianyu-build/rootfs/var/lib/waydroid 2>/dev/null; ls -la /root/qianyu-build/rootfs/var/lib/waydroid/images 2>/dev/null
echo "== qianyu modules =="; ls /root/qianyu-build/rootfs/etc/qianyu/modules/ 2>/dev/null
echo "== docs dir =="; ls -la /root/qianyu-build/rootfs/usr/share/qianyu/docs/ 2>/dev/null
echo "== manual desktop =="; cat /root/qianyu-build/rootfs/usr/share/applications/qianyu-manual.desktop 2>/dev/null; ls /root/qianyu-build/rootfs/etc/skel/Desktop/ 2>/dev/null
echo "== wallpaper current in rootfs =="; md5sum /root/qianyu-build/rootfs/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png 2>/dev/null