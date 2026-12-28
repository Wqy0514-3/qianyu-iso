set -e
R=/root/qianyu-build/rootfs
V=1.1
# --- os-release / lsb / issue / motd ---
ls -la $R/etc/os-release $R/usr/lib/os-release 2>/dev/null | head -3 || true
for f in $R/etc/os-release $R/usr/lib/os-release; do [ -f "$f" ] && [ ! -L "$f" ] && sed -i -e 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' -e 's/^VERSION_ID="1\.0"/VERSION_ID="1.1"/' -e 's/^VERSION="1\.0 /VERSION="1.1 /' "$f"; done
sed -i -e 's/DISTRIB_RELEASE=1\.0/DISTRIB_RELEASE=1.1/' -e 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' $R/etc/lsb-release
sed -i 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' $R/etc/issue $R/etc/issue.net $R/etc/motd
# --- config / branding module ---
sed -i 's/QIANYU_VERSION="1\.0"/QIANYU_VERSION="1.1"/' $R/etc/qianyu/qianyu.conf
sed -i 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' $R/etc/qianyu/modules/00-branding.sh
# --- CLI ---
sed -i 's/: "${QIANYU_VERSION:=1\.0}"/: "${QIANYU_VERSION:=1.1}"/' $R/usr/bin/qianyu
sed -i 's/apk init \[镜像包路径\]    初始化 Waydroid 安卓系统（首次使用需联网下载约 1GB 镜像）/apk init                 初始化 Waydroid 安卓系统（镜像已内置，无需联网）/' $R/usr/bin/qianyu
# --- firstlogin ---
sed -i 's/欢迎使用 qianyu 1\.0 LTS/欢迎使用 qianyu 1.1 LTS/' $R/usr/lib/qianyu/qianyu-firstlogin.sh
# --- calamares branding ---
sed -i 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' $R/etc/calamares/branding/kubuntu/show.qml
sed -i 's/#0b3a66/#D6457F/g' $R/etc/calamares/branding/kubuntu/show.qml
sed -i -e 's/version:             1\.0 LTS/version:             1.1 LTS/' -e 's/shortVersion:        qianyu-1\.0/shortVersion:        qianyu-1.1/' -e 's/shortVersionedName:  qianyu 1\.0 LTS/shortVersionedName:  qianyu 1.1 LTS/' $R/etc/calamares/branding/kubuntu/branding.desc
# --- remaining 1.0 LTS strings in branding/config dirs ---
grep -rIl "1\.0 LTS" $R/etc $R/usr/share/qianyu $R/usr/lib/qianyu $R/usr/bin/qianyu $R/usr/share/plasma/look-and-feel $R/usr/share/plymouth $R/usr/share/wallpapers 2>/dev/null | grep -v '/etc/ssl' | while read -r f; do sed -i 's/qianyu 1\.0 LTS/qianyu 1.1 LTS/g' "$f" || true; done
echo "== verify =="
head -5 $R/etc/os-release $R/etc/lsb-release; cat $R/etc/issue; grep -n VERSION $R/etc/qianyu/qianyu.conf
grep -n 'qianyu 1\.[01]' $R/usr/bin/qianyu | head -3
grep -n '1\.[01]' $R/etc/calamares/branding/kubuntu/branding.desc | head -5
grep -n '1\.1 LTS' $R/etc/calamares/branding/kubuntu/show.qml
echo VERSION_STEP_OK