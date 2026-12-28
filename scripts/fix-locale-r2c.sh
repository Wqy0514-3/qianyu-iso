R=/root/qianyu-build/rootfs
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:zh\n' > $R/etc/locale.conf
# ensure trailing newline on /etc/environment
tail -c1 $R/etc/environment | od -An -c | grep -q '\\n' || echo >> $R/etc/environment
cat $R/etc/locale.conf; echo ==; tail -4 $R/etc/environment; echo ==
ls $R/usr/lib/locale/
chroot $R locale -a
# check calamares will not reset locale to en_US: inspect locale module + brand
ls $R/etc/calamares/modules/ | head -40
cat $R/etc/calamares/modules/locale.conf 2>/dev/null
grep -rn "en_US" $R/etc/calamares/ 2>/dev/null | head