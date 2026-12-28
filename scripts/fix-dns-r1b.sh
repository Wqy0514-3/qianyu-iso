R=/root/qianyu-build/rootfs
echo "== hostname file =="; ls -la $R/etc/hostname; cat $R/etc/hostname; echo
printf 'qianyu\n' > $R/etc/hostname
cp /root/qianyu-build/wsl-resolv.conf.bak $R/run/systemd/resolve/stub-resolv.conf
echo "== chroot resolution test =="; chroot $R getent hosts qy69.cn || echo RESOLVE_FAIL
chroot $R bash -lc 'LANG=zh_CN.UTF-8 locale 2>&1 | head -3'
ls -la $R/etc/resolv.conf $R/run/systemd/resolve/stub-resolv.conf