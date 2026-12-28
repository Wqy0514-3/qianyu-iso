cd /tmp
wget -q -O sf_sys.html -T 20 "https://sourceforge.net/projects/waydroid/files/images/system/lineage/waydroid_x86_64/"
wc -c sf_sys.html
grep -oE 'title="[^"]+"' sf_sys.html | head -20
grep -oE '/projects/waydroid/files/images/system/lineage/waydroid_x86_64/[^"]+' sf_sys.html | sort -u | head -20