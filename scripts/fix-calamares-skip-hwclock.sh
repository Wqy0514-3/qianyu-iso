#!/bin/bash
set -e
S=/root/qianyu-build/rootfs/etc/calamares/settings.conf
cp -n "$S" "$S.bak-before-hwclock" || true
grep -v -E "^  - hwclock$|^  - pkgselect$|^  - contextualprocess@pkgselect_action$|^  - contextualprocess@pkgselect_snap_action$" "$S" > "$S.new"
mv "$S.new" "$S"
sed -n '36,78p' "$S"
echo ====
cat /root/qianyu-build/rootfs/etc/calamares/modules/packages.conf