#!/bin/bash
# 补：在 chroot 中安装 librsvg2-bin 后重新渲染启动画面 PNG，并重建 initrd 写入 casper
set -x
R=/root/qianyu-build/rootfs
B=/root/qianyu-build
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null; done
chroot $R apt-get update -qq 2>&1 | tail -1
chroot $R env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends librsvg2-bin 2>&1 | tail -2
chroot $R which rsvg-convert

cat > $R/tmp/qianyu-banner.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="760" height="330" viewBox="0 0 760 330">
  <image x="316" y="6" width="128" height="128" xlink:href="/tmp/qianyu-logo.png"/>
  <text x="380" y="196" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="700" font-size="60" fill="#0B2A5B">qianyu 1.0 LTS</text>
  <text x="380" y="244" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="400" font-size="24" fill="#4C6B8A">蒙阴乾羽网络科技有限公司  ·  qy69.cn</text>
  <text x="380" y="292" text-anchor="middle" font-family="Noto Sans CJK SC" font-weight="400" font-size="20" fill="#7C93AD">正在启动，请稍候…</text>
</svg>
EOF
cat > $R/tmp/qianyu-dot.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
  <circle cx="12" cy="12" r="7" fill="#0A6CE8"/>
</svg>
EOF
chroot $R rsvg-convert -w 128 -h 128 /usr/share/icons/hicolor/scalable/apps/qianyu.svg -o /tmp/qianyu-logo.png
chroot $R rsvg-convert /tmp/qianyu-banner.svg -o /tmp/qianyu-banner.png
chroot $R rsvg-convert /tmp/qianyu-dot.svg -o /tmp/qianyu-dot.png
ls -l $R/tmp/qianyu-banner.png $R/tmp/qianyu-dot.png
T=$R/usr/share/plymouth/themes/qianyu
cp -f $R/tmp/qianyu-banner.png $T/banner.png
cp -f $R/tmp/qianyu-dot.png $T/dot.png
cp -f $R/tmp/qianyu-banner.png $OV/usr/share/plymouth/themes/qianyu/banner.png
cp -f $R/tmp/qianyu-dot.png $OV/usr/share/plymouth/themes/qianyu/dot.png
rm -f $R/tmp/qianyu-banner.svg $R/tmp/qianyu-dot.svg $R/tmp/qianyu-logo.png $R/tmp/qianyu-banner.png $R/tmp/qianyu-dot.png
ls -l $T/

chroot $R /usr/sbin/update-initramfs -c -k 7.0.0-31-generic 2>&1 | tail -2
lsinitramfs $R/boot/initrd.img-7.0.0-31-generic > /tmp/initrd2.list
grep -i 'plymouth/themes/qianyu' /tmp/initrd2.list
grep -q 'themes/qianyu/banner.png' /tmp/initrd2.list && grep -q 'themes/qianyu/dot.png' /tmp/initrd2.list && echo IMAGES_IN_INITRD_OK
cp -f $R/boot/initrd.img-7.0.0-31-generic $B/iso_tree/casper/initrd
rm -f $R/boot/initrd.img-7.0.0-31-generic $R/boot/initrd.img.old
echo "=== RENDER+INITRD DONE ==="