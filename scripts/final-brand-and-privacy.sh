#!/bin/bash
# 最终轮：qianyu 品牌启动画面（美化）+ 隐私清理（不向外部服务器发送数据）+ 首次登录欢迎
set -x
R=/root/qianyu-build/rootfs
B=/root/qianyu-build
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
for d in dev dev/pts proc sys run; do mount --bind /$d $R/$d 2>/dev/null; done

################ A. 渲染启动画面素材（rsvg-convert）
chroot $R env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends librsvg2-bin 2>&1 | tail -2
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
ls -l $R/tmp/qianyu-banner.png $R/tmp/qianyu-dot.png $R/tmp/qianyu-logo.png

################ B. 安装 qianyu plymouth 主题（script 模块）
T=$R/usr/share/plymouth/themes/qianyu
mkdir -p $T
cp -f $OV/usr/share/plymouth/themes/qianyu/qianyu.plymouth $T/
cp -f $OV/usr/share/plymouth/themes/qianyu/qianyu.script $T/
cp -f $R/tmp/qianyu-banner.png $T/banner.png
cp -f $R/tmp/qianyu-dot.png $T/dot.png
cp -f $R/tmp/qianyu-banner.png $OV/usr/share/plymouth/themes/qianyu/banner.png
cp -f $R/tmp/qianyu-dot.png $OV/usr/share/plymouth/themes/qianyu/dot.png
rm -f $R/tmp/qianyu-banner.svg $R/tmp/qianyu-dot.svg $R/tmp/qianyu-logo.png $R/tmp/qianyu-banner.png $R/tmp/qianyu-dot.png
rm -rf $R/usr/share/plymouth/themes/qianyu-text $R/usr/share/plymouth/themes/kubuntu-logo $R/usr/share/plymouth/themes/kubuntu-text
ln -sfn /usr/share/plymouth/themes/qianyu/qianyu.plymouth $R/etc/alternatives/default.plymouth
mkdir -p $R/etc/plymouth
cat > $R/etc/plymouth/plymouthd.conf <<'EOF'
[Daemon]
Theme=qianyu
ShowDelay=0
DeviceTimeout=8
EOF

################ C. 同步 overlay 里本轮改动到 rootfs
install -m 644 -D $OV/etc/firefox/policies/policies.json $R/etc/firefox/policies/policies.json || { mkdir -p $R/etc/firefox/policies && cp -f $OV/etc/firefox/policies/policies.json $R/etc/firefox/policies/policies.json; }
cp -f $OV/usr/lib/qianyu/qianyu-firstlogin.sh $R/usr/lib/qianyu/qianyu-firstlogin.sh
chmod 755 $R/usr/lib/qianyu/qianyu-firstlogin.sh
python3 -c "import json,sys; json.load(open('$R/etc/firefox/policies/policies.json')); print('policies json ok')" 2>/dev/null || python -c "import json; json.load(open('$R/etc/firefox/policies/policies.json')); print('policies json ok')" 2>/dev/null || echo "warn: json check skipped"

################ D. 隐私清理：移除遥测/上报/位置/kdeconnect/欢迎向导 等
bash /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/telemetry-off.sh

################ E. 重新生成 initrd（包含新 qianyu 主题）并替换 live ISO 的 casper/initrd
chroot $R /usr/sbin/update-initramfs -c -k 7.0.0-31-generic 2>&1 | tail -3
lsinitramfs $R/boot/initrd.img-7.0.0-31-generic | grep -iE 'plymouth/themes|qianyu' | head -12
lsinitramfs $R/boot/initrd.img-7.0.0-31-generic | grep -iE 'script\.so' | head -3
cp -f $R/boot/initrd.img-7.0.0-31-generic $B/iso_tree/casper/initrd
rm -f $R/boot/initrd.img-7.0.0-31-generic $R/boot/initrd.img.old
echo "=== ALL DONE ==="