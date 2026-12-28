set -e
R=/root/qianyu-build/rootfs
# 1) locale.gen ensure
grep -q '^zh_CN.UTF-8' $R/etc/locale.gen || echo 'zh_CN.UTF-8 UTF-8' >> $R/etc/locale.gen
grep -q '^en_US.UTF-8' $R/etc/locale.gen || echo 'en_US.UTF-8 UTF-8' >> $R/etc/locale.gen
# 2) generate
chroot $R locale-gen 2>&1 | tail -5
echo "== locale -a =="
chroot $R locale -a | grep -Ei '^(zh_CN|en_US|C\.)'
# 3) default locale files (with clean newlines)
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:zh\nLC_ALL=\n' > $R/etc/default/locale
cp -f $R/etc/default/locale $R/etc/locale.conf
python3 - <<'PY'
p='/root/qianyu-build/rootfs/etc/environment'
s=open(p).read()
print(repr(s[-200:]))
PY
# 4) skel plasma-localerc
cat > $R/etc/skel/.config/plasma-localerc <<'EOF'
[Formats]
LANG=zh_CN.UTF-8

[Translations]
LANGUAGE=zh_CN:zh
EOF
chmod 644 $R/etc/skel/.config/plasma-localerc
# 5) verify
echo "== verify =="
chroot $R bash -c 'LANG=zh_CN.UTF-8 locale | head -3'
ls -la $R/usr/lib/locale/