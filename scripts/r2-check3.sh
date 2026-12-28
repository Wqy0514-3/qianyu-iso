R=/root/qianyu-build/rootfs
cat > $R/tmp/qa_doctor.py <<'PYEOF'
import pathlib
p = pathlib.Path('/usr/bin/qianyu')
t = p.read_text(encoding='utf-8')
old = '  check "系统介绍文档可读" "test -r /usr/share/qianyu/docs/SYSTEM.md"'
new = '  check "系统介绍文档可读" "test -r /usr/share/qianyu/docs/SYSTEM.md"\n  check "中文图文手册可读" "test -r /usr/share/qianyu/docs/manual.html"'
if '中文图文手册可读' not in t:
    t = t.replace(old, new, 1)
p.write_text(t, encoding='utf-8')
print('DOCTOR_PATCHED')
PYEOF
chroot $R python3 /tmp/qa_doctor.py
bash -n $R/usr/bin/qianyu && echo CLI_SYNTAX_OK
# overlay sync again for the modified bits
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
cp -f $R/usr/bin/qianyu $OV/usr/bin/qianyu
cp -f $R/etc/qianyu/modules/70-docs.sh $OV/etc/qianyu/modules/70-docs.sh
cp -f $R/etc/qianyu/manifest.json $OV/etc/qianyu/manifest.json
cp -f $R/etc/systemd/system/qianyu-firstboot.service $OV/etc/systemd/system/qianyu-firstboot.service 2>/dev/null || { mkdir -p $OV/etc/systemd/system; cp -f $R/etc/systemd/system/qianyu-firstboot.service $OV/etc/systemd/system/; }
cp -f $R/usr/lib/qianyu/qianyu-firstboot.sh $R/usr/lib/qianyu/qianyu-firstlogin.sh $OV/usr/lib/qianyu/
chmod 0755 $R/usr/bin/qianyu $R/usr/lib/qianyu/*.sh $R/etc/qianyu/modules/*.sh
echo SYNC2_OK