R=/root/qianyu-build/rootfs
cat > /tmp/t.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="400" height="250" viewBox="0 0 400 250">
<image x="0" y="0" width="400" height="250" xlink:href="file:///usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png"/>
<rect x="50" y="200" width="300" height="30" rx="15" fill="#ffffff" fill-opacity="0.8"/>
</svg>
EOF
cp /tmp/t.svg $R/tmp/t.svg
cp /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png $R/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png
chroot $R rsvg-convert /tmp/t.svg -o /tmp/t.png 2>&1 | head -5
cp $R/tmp/t.png /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/vm/shots/test-rsvg.png
ls -la $R/tmp/t.png