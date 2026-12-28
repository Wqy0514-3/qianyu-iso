R=/root/qianyu-build/rootfs
echo "== policies.json =="
cat $R/etc/firefox/policies/policies.json
echo
echo "== other firefox configs =="
ls -la $R/etc/firefox/ $R/etc/firefox/policies/ 2>/dev/null
find $R/etc/firefox $R/usr/lib/firefox -maxdepth 2 -name '*.js' -o -maxdepth 2 -name '*.cfg' -o -maxdepth 2 -name '*.conf' 2>/dev/null | head -20
echo "== firefox pref files =="
ls -la $R/usr/lib/firefox/distribution/ $R/usr/lib/firefox/defaults/pref/ 2>/dev/null | head -30
for f in $R/usr/lib/firefox/distribution/*.js $R/usr/lib/firefox/defaults/pref/*.js; do [ -f "$f" ] && { echo "--- $f"; cat "$f"; }; done 2>/dev/null | head -60
echo "== skel firefox profile =="
ls -la $R/etc/skel/.mozilla 2>/dev/null; find $R/etc/skel -iname '*firefox*' -o -iname '*mozilla*' | head
echo "== dpkg firefox =="
chroot $R dpkg -l | grep -i firefox
echo "== /etc/hosts =="
cat $R/etc/hosts
echo "== resolv.conf =="
cat $R/etc/resolv.conf