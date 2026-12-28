R=/root/qianyu-build/rootfs
grep -rl "手册\|docs" $R/etc/skel $R/usr/share/applications $R/usr/share/qianyu $R/etc/qianyu 2>/dev/null | head -20
echo "== applications with qianyu =="
ls $R/usr/share/applications | grep -i qianyu
echo "== cat any manual desktop =="
grep -l "qianyu docs\|手册" $R/usr/share/applications/*.desktop 2>/dev/null | while read f; do echo "--- $f"; cat "$f"; done
echo "== /usr/share/qianyu tree =="
find $R/usr/share/qianyu -maxdepth 3 | head -60
echo "== html in qianyu? =="
find $R/usr/share/qianyu $R/usr/share/doc/qianyu -name '*.html' 2>/dev/null | head
echo "== docs md head =="
head -20 $R/usr/share/qianyu/docs/TUTORIAL.md
echo "== file encoding =="
file $R/usr/share/qianyu/docs/*.md
echo "== /etc/qianyu/AGENTS.md =="
cat $R/etc/qianyu/AGENTS.md | head -30