R=/root/qianyu-build/rootfs
B=/root/qianyu-build
sed -i 's/^TimeoutStartSec=120/TimeoutStartSec=300/' $R/etc/systemd/system/qianyu-firstboot.service
grep -n TimeoutStartSec $R/etc/systemd/system/qianyu-firstboot.service
echo "== grub cfg =="
cat $B/iso_tree/boot/grub/grub.cfg
echo "== kubuntu mentions in grub/loopback =="
grep -in "kubuntu\|ubuntu" $B/iso_tree/boot/grub/grub.cfg $B/iso_tree/boot/grub/loopback.cfg | head -10 || true
# doctor: 检查中文图文手册
python3 - <<'PYEOF'
import pathlib
p = pathlib.Path('/root/qianyu-build/rootfs/usr/bin/qianyu')
t = p.read_text(encoding='utf-8')
old = '  check "系统介绍文档可读" "test -r /usr/share/qianyu/docs/SYSTEM.md"'
new = '  check "系统介绍文档可读" "test -r /usr/share/qianyu/docs/SYSTEM.md"\n  check "中文图文手册可读" "test -r /usr/share/qianyu/docs/manual.html"'
if '中文图文手册可读' not in t:
    t = t.replace(old, new, 1)
p.write_text(t, encoding='utf-8')
print('DOCTOR_PATCHED')
PYEOF
bash -n $R/usr/bin/qianyu && echo CLI_SYNTAX_OK