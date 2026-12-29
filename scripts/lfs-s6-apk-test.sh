#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
set -x
/usr/bin/qianyu-apk --version
/usr/bin/qianyu-apk --info /sources/s6/waydroid/apk/com.darkempire78.opencalculator_53.apk
echo "info-rc=$?"
/usr/bin/qianyu-apk --info /sources/s6/waydroid/apk/org.jpi59.ethicqrscanner_4.apk
echo "info-rc=$?"
mkdir -p /sources/s6/waydroid/preview-apk
rm -f /sources/s6/waydroid/preview-apk/*.png
/usr/bin/qianyu-apk --preview /sources/s6/waydroid/preview-apk
echo "preview-rc=$?"
ls -l /sources/s6/waydroid/preview-apk
set +x
echo "APK-TEST-DONE"