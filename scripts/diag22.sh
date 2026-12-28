cd /root/qianyu-build/wd-img
SYS=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
echo "== redirect chain of /download =="
timeout 40 wget --spider -S -T 15 "https://sourceforge.net/projects/waydroid/files/images/system/lineage/waydroid_x86_64/$SYS/download" 2>&1 | grep -Ei 'HTTP/|Location|Length' | head -12
echo "== try direct variants =="
for U in "https://master.dl.sourceforge.net/project/waydroid/images/system/lineage/waydroid_x86_64/$SYS" "https://downloads.sourceforge.net/project/waydroid/images/system/lineage/waydroid_x86_64/$SYS" "https://master.dl.sourceforge.net/project/waydroid/files/images/system/lineage/waydroid_x86_64/$SYS?viasf=1"; do
  echo "-- $U"
  timeout 20 wget --spider -S -T 10 "$U" 2>&1 | grep -Ei 'HTTP/|Length' | head -4
done