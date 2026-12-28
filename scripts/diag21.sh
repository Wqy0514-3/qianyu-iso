pkill -f 'wget -c -q --show-progress' || true
cd /root/qianyu-build/wd-img
SYS=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
VEN=lineage-20.0-20260927-MAINLINE-waydroid_x86_64-vendor.zip
for M in master.dl.sourceforge.net downloads.sourceforge.net netix.dl.sourceforge.net; do
  echo "== mirror $M =="
  timeout 25 wget --spider -S -T 12 "https://$M/project/waydroid/files/images/system/lineage/waydroid_x86_64/$SYS" 2>&1 | grep -Ei 'HTTP/|Length|Location' | head -6
done
echo "== speed test 6s from master =="
timeout 8 wget -q -O /tmp/speedtest.part -T 10 "https://master.dl.sourceforge.net/project/waydroid/files/images/system/lineage/waydroid_x86_64/$SYS" 2>/dev/null; ls -la /tmp/speedtest.part; rm -f /tmp/speedtest.part