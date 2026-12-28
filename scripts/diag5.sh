R=/root/qianyu-build/rootfs
sed -n '63,84p' $R/usr/bin/qianyu
echo "== search docs cmd =="
awk '/^cmd_docs\(\)/,/^}/' $R/usr/bin/qianyu
echo "== search xdg-open/html/md refs =="
grep -n "xdg-open\|html\|less\|md\b\|docs" $R/usr/bin/qianyu | head -30