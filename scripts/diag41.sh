R=/root/qianyu-build/rootfs
for f in 00-branding 50-desktop-theme 70-docs 20-input-method; do echo "===== $f ====="; cat $R/etc/qianyu/modules/$f.sh; echo; done
echo "===== systemctl waydroid-container ====="; ls -la $R/etc/systemd/system/multi-user.target.wants/ | grep -i waydroid; ls $R/usr/lib/systemd/system/ | grep -i waydroid
echo "===== qianyu.conf ====="; cat $R/etc/qianyu/qianyu.conf