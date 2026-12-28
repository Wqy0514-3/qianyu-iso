cd /tmp
echo "== system zips (latest 15) =="
grep -oE 'lineage-[0-9.]+-[0-9]+-[A-Z]+-waydroid_x86_64-system\.zip' sf_sys.html | sort -u | tail -12
echo "== vendor dir =="
wget -q -O sf_ven.html -T 20 "https://sourceforge.net/projects/waydroid/files/images/vendor/waydroid_x86_64/"
grep -oE 'lineage-[0-9.]+-[0-9]+-[A-Z]+-waydroid_x86_64-vendor\.zip' sf_ven.html | sort -u | tail -12
echo "== sizes info =="
grep -oE 'title="[^"]*waydroid_x86_64-(system|vendor)\.zip[^"]*"' sf_sys.html sf_ven.html | tail -6 | cut -c1-300