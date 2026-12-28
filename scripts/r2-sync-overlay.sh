set -e
R=/root/qianyu-build/rootfs
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
mkdir -p $OV/etc $OV/usr/share $OV/usr/lib $OV/usr/bin $OV/usr/lib/plasma 2>/dev/null || true
cp -a $R/etc/qianyu/. $OV/etc/qianyu/
cp -a $R/usr/share/qianyu/. $OV/usr/share/qianyu/
mkdir -p $OV/usr/share/plasma/look-and-feel/org.qianyu.win11 $OV/usr/share/plymouth/themes/qianyu $OV/usr/share/color-schemes $OV/usr/share/wallpapers/qianyu/contents/images $OV/usr/share/icons/hicolor/scalable/apps $OV/usr/share/applications $OV/usr/lib/qianyu $OV/usr/bin $OV/etc/skel/.config $OV/etc/calamares/branding/kubuntu $OV/etc/systemd/resolved.conf.d $OV/usr/lib
cp -a $R/usr/share/plasma/look-and-feel/org.qianyu.win11/. $OV/usr/share/plasma/look-and-feel/org.qianyu.win11/
cp -a $R/usr/share/plymouth/themes/qianyu/. $OV/usr/share/plymouth/themes/qianyu/
cp -f $R/usr/share/color-schemes/qianyu.colors $OV/usr/share/color-schemes/
cp -f $R/usr/share/wallpapers/qianyu/metadata.json $OV/usr/share/wallpapers/qianyu/
cp -f $R/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper.png $OV/usr/share/wallpapers/qianyu/contents/images/
cp -f $R/usr/share/icons/hicolor/scalable/apps/qianyu.svg $OV/usr/share/icons/hicolor/scalable/apps/
cp -f $R/usr/share/applications/qianyu-manual.desktop $OV/usr/share/applications/
cp -a $R/usr/lib/qianyu/. $OV/usr/lib/qianyu/
cp -f $R/usr/bin/qianyu $OV/usr/bin/qianyu
cp -f $R/etc/skel/.config/kwinrc $R/etc/skel/.config/plasma-localerc $OV/etc/skel/.config/
cp -f $R/etc/calamares/branding/kubuntu/show.qml $R/etc/calamares/branding/kubuntu/branding.desc $OV/etc/calamares/branding/kubuntu/
cp -f $R/etc/systemd/resolved.conf.d/10-qianyu-dns.conf $OV/etc/systemd/resolved.conf.d/
cp -f $R/etc/lsb-release $R/etc/issue $R/etc/issue.net $R/etc/motd $R/etc/environment $R/etc/hostname $R/etc/hosts $OV/etc/
cp -f $R/usr/lib/os-release $OV/usr/lib/os-release
echo SYNC_OVERLAY_OK