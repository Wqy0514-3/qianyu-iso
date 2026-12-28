R=/root/qianyu-build/rootfs
A=$R/usr/share/locale/zh_CN/LC_MESSAGES
B=$R/usr/share/locale-langpack/zh_CN/LC_MESSAGES
ls -la $A/konsole.mo $B/konsole.mo $A/dolphin.mo $B/dolphin.mo $A/systemsettings.mo $B/systemsettings.mo 2>&1
echo "== grep chinese counts =="
for f in $A/konsole.mo $B/konsole.mo $A/systemsettings.mo $B/systemsettings.mo $A/plasma_applet_org.kde.desktopcontainment.mo $B/plasma_applet_org.kde.desktopcontainment.mo; do
  [ -f "$f" ] && echo "$(grep -a -c '文件' "$f" 2>/dev/null || echo 0) $(du -h "$f" | cut -f1) $f"
done
echo "== how many mo in A vs B =="
ls $A | wc -l; ls $B | wc -l
echo "== which in B not in A (sample) =="
comm -13 <(ls $A) <(ls $B) | head -20
echo "== which in A not in B (sample) =="
comm -23 <(ls $A) <(ls $B) | head -20
echo "== locale-langpack dir =="
ls $R/usr/share/locale-langpack
echo "== env XDG dirs =="
grep -rn "locale-langpack" $R/etc 2>/dev/null | head
echo "== checks: plasma desktop context menu via desktopcontainment mo =="
grep -a -o '添加面板' $B/plasma_applet_org.kde.desktopcontainment.mo | head -2
grep -a -o '添加面板' $A/plasma_applet_org.kde.desktopcontainment.mo | head -2
echo "== konsole menu strings in B =="
grep -a -o '书签' $B/konsole.mo | head -2
grep -a -o '设置' $B/konsole.mo | head -2
echo "== files inside langpack zh_CN for kcm =="
ls $B | grep -c '^kcm_'
ls $B | grep '^kcm_' | head -15