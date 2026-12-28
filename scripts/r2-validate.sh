R=/root/qianyu-build/rootfs
echo "== mounts =="; mount | grep -i rootfs || echo none
echo "== syntax =="
for f in $R/usr/bin/qianyu $R/usr/bin/qianyu-waydroid-ui $R/usr/lib/qianyu/*.sh $R/etc/qianyu/modules/*.sh; do bash -n "$f" || echo "SYNTAX_FAIL $f"; done; echo syntax_checked
echo "== json =="; chroot $R python3 -c "import json;json.load(open('/etc/qianyu/manifest.json'));json.load(open('/usr/share/plasma/look-and-feel/org.qianyu.win11/metadata.json'));json.load(open('/usr/share/wallpapers/qianyu/metadata.json'));print('JSON_OK')"
echo "== cli in chroot =="; chroot $R env LANG=zh_CN.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/bin/qianyu version
chroot $R env LANG=zh_CN.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin bash /etc/qianyu/modules/40-waydroid-apk.sh brief
chroot $R env LANG=zh_CN.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin bash /etc/qianyu/modules/50-desktop-theme.sh status
echo "== rootfs size =="; du -sh $R