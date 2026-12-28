R=/root/qianyu-build/rootfs
echo "== binder in 6.8 =="
find $R/lib/modules/6.8.0-163-generic -name 'binder*' 2>/dev/null | head
ls $R/lib/modules/6.8.0-163-generic/kernel/drivers/android/ 2>/dev/null | head
echo "== linux-modules-extra packages =="
chroot $R dpkg -l | grep -E 'linux-modules|linux-image' | awk '{print $2,$3}'
echo "== waydroid ui script =="
cat $R/usr/bin/qianyu-waydroid-ui 2>/dev/null | head -60
echo "== net =="
which wget; wget -q -O /dev/null --timeout=10 https://ota.waydroid.ink/api/v1/system && echo OTA_OK || echo OTA_FAIL
wget -q -O /tmp/ota.json --timeout=15 https://ota.waydroid.ink/api/v1/system; echo "rc=$?"; head -c 800 /tmp/ota.json 2>/dev/null; echo
wget -q -O /dev/null --timeout=10 https://github.com && echo GH_OK || echo GH_FAIL
echo "== weston/cage available? =="
chroot $R apt-cache policy weston cage 2>/dev/null | head -12