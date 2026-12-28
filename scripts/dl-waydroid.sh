mkdir -p /root/qianyu-build/wd-img
cd /root/qianyu-build/wd-img
SYS=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
VEN=lineage-20.0-20260927-MAINLINE-waydroid_x86_64-vendor.zip
wget -c -q --show-progress --progress=dot:giga -T 60 -t 3 -O system.zip "https://sourceforge.net/projects/waydroid/files/images/system/lineage/waydroid_x86_64/$SYS/download" 2> dl_system.log
echo "sys rc=$? size=$(stat -c %s system.zip 2>/dev/null)" >> dl_status.txt
wget -c -q --progress=dot:giga -T 60 -t 3 -O vendor.zip "https://sourceforge.net/projects/waydroid/files/images/vendor/waydroid_x86_64/$VEN/download" 2> dl_vendor.log
echo "ven rc=$? size=$(stat -c %s vendor.zip 2>/dev/null)" >> dl_status.txt
echo ALLDONE >> dl_status.txt