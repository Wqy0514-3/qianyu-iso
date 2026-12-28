R=/root/qianyu-build/rootfs
find $R/usr/lib/waydroid -maxdepth 3 | head -40
echo "=="
grep -rn "preinstalled_images_paths\|images_path\s*=\|images_path\"" $R/usr/lib/waydroid/tools/ 2>/dev/null | head -20