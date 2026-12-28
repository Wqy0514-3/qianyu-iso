R=/root/qianyu-build/rootfs
ls -la $R/etc/default/locale $R/etc/locale.conf
cat $R/etc/default/locale
echo "==== env"
cat $R/etc/environment | tail -5
cat > $R/etc/skel/.config/plasma-localerc <<'EOF'
[Formats]
LANG=zh_CN.UTF-8

[Translations]
LANGUAGE=zh_CN:zh
EOF
chmod 644 $R/etc/skel/.config/plasma-localerc
cat $R/etc/skel/.config/plasma-localerc
echo "==== verify"
chroot $R bash -c 'LANG=zh_CN.UTF-8 locale | head -3'
ls -la $R/usr/lib/locale/
echo "==== environment.d 10"
cat $R/etc/environment.d/10-qianyu.conf | head -4