R=/root/qianyu-build/rootfs
echo "== net check =="
curl -s -o /dev/null -w "github:%{http_code}\n" --max-time 10 https://github.com
curl -s -o /dev/null -w "waydroid-ota:%{http_code}\n" --max-time 10 https://ota.waydroid.ink/api/v1/system
curl -s --max-time 10 https://ota.waydroid.ink/api/v1/system | head -c 600; echo
echo "== binder modules in rootfs =="
find $R/lib/modules -name 'binder*' 2>/dev/null | head
ls $R/lib/modules/ 2>/dev/null
echo "== waydroid pkg files =="
chroot $R dpkg -L waydroid 2>/dev/null | grep -E 'bin/|/usr/lib/waydroid|/etc' | head -30
echo "== waydroid dirs =="
ls -la $R/var/lib/waydroid 2>/dev/null; ls -la $R/etc/waydroid* 2>/dev/null
echo "== waydroid config =="
cat $R/etc/waydroid/waydroid.cfg 2>/dev/null | head -30
echo "== module 40 =="
cat $R/etc/qianyu/modules/40-waydroid-apk.sh
echo "== resolv =="
ls -la $R/etc/resolv.conf