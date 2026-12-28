R=/root/qianyu-build/rootfs
echo "== locale -a =="
chroot $R locale -a 2>&1 | head -20
echo "== /usr/lib/locale =="
ls -la $R/usr/lib/locale/ 2>&1 | head
ls $R/usr/lib/locale/locale-archive 2>&1; du -sh $R/usr/lib/locale 2>/dev/null
echo "== /etc/locale.gen =="
grep -v '^#' $R/etc/locale.gen 2>/dev/null | grep -v '^$' | head
ls -la $R/etc/locale.gen 2>&1
echo "== locale.conf / default =="
cat $R/etc/locale.conf; cat $R/etc/default/locale
echo "== profile =="
cat $R/etc/skel/.config/fcitx5/profile
echo "== rime dirs =="
ls -la $R/etc/skel/.config/fcitx5/rime/ 2>/dev/null
ls -la $R/etc/skel/.local/share/fcitx5/rime/ 2>/dev/null
ls $R/usr/share/rime-data 2>/dev/null | head
ls $R/usr/share/fcitx5/rime 2>/dev/null | head
echo "== docs =="
ls -la $R/usr/share/qianyu/docs/
grep -n "docs)" -A 40 $R/usr/bin/qianyu | sed -n '1,60p'