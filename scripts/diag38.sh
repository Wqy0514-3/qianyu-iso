R=/root/qianyu-build/rootfs
echo "== qianyu-firstboot.service =="; cat $R/etc/systemd/system/qianyu-firstboot.service
echo "== firstboot script =="; FB=$(grep -oP 'ExecStart=\K.*' $R/etc/systemd/system/qianyu-firstboot.service | awk '{print $1}'); echo "FB=$FB"; cat $R$FB 2>/dev/null
echo "== qianyu-firstlogin.sh =="; cat $R/usr/lib/qianyu/qianyu-firstlogin.sh
echo "== /etc/qianyu dir =="; ls -la $R/etc/qianyu/ $R/etc/qianyu/templates/ 2>/dev/null
echo "== autostart =="; ls -la $R/etc/skel/.config/autostart/ 2>/dev/null; cat $R/etc/skel/.config/autostart/*.desktop 2>/dev/null | head -30