R=/root/qianyu-build/rootfs
chroot $R python3 -c "import json;json.load(open('/etc/qianyu/manifest.json'));json.load(open('/etc/firefox/policies/policies.json'));json.load(open('/usr/lib/firefox/distribution/policies.json'));print('JSON_OK')"
for f in $R/usr/bin/qianyu $R/usr/bin/qianyu-waydroid-ui $R/usr/lib/qianyu/*.sh $R/etc/qianyu/modules/*.sh; do bash -n "$f" || echo "SYNTAX_FAIL $f"; done; echo SYNTAX_OK
ls $R/etc/skel/桌面 $R/etc/skel/.local/share/konsole $R/etc/skel/.config/konsolerc $R/etc/skel/.local/share/color-schemes $R/etc/xdg/kdeglobals $R/usr/lib/firefox/distribution/extensions
ls $R/etc/skel | tr '\n' ' '; echo
umount $R/mnt/qvendor 2>/dev/null || true
mount | grep qvendor || echo no_vendor_mount