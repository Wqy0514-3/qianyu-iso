#!/bin/bash
R=/root/qianyu-build/rootfs
echo "=== start-kubuntu-live-env ==="
cat "$R/usr/libexec/start-kubuntu-live-env"
echo "=== sddm autologin search ==="
grep -rn 'Autologin' "$R/etc/" 2>/dev/null | head
ls -la "$R"/etc/sddm.conf "$R"/etc/sddm.conf.d/ 2>/dev/null
echo "=== casper scripts ==="
ls "$R/usr/lib/casper" 2>/dev/null | head -20
grep -rn 'USERNAME\|kubuntu' "$R/etc/casper.conf" | head
echo "=== kubuntu-desktop settings pkgs ==="
ls "$R/etc/calamares/modules/" | head -50
echo "--- shellprocess_add386arch"
cat "$R/etc/calamares/modules/shellprocess_add386arch.conf"
echo "--- shellprocess_fixconkeys"
cat "$R/etc/calamares/modules/shellprocess_fixconkeys_part1.conf"
echo "--- pkgselect_context"
cat "$R/etc/calamares/modules/pkgselect_context.conf" 2>/dev/null
echo "--- pkgselect_snap"
cat "$R/etc/calamares/modules/pkgselect_snap_context.conf" 2>/dev/null
echo "--- shellprocess_logs"
cat "$R/etc/calamares/modules/shellprocess_logs.conf" 2>/dev/null
echo "=== look and feel org.kubuntu.desktop contents ==="
find "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop" -maxdepth 3 | head -30
echo "--- look and feel kubuntu layout.js?"
ls "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop/contents/layout.js" 2>/dev/null && head -20 "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop/contents/layout.js"
echo "=== plasmoids ==="
ls "$R/usr/share/plasma/plasmoids/" | head -60
echo "=== plasma themes ==="
ls "$R/usr/share/plasma/desktoptheme/"
echo "=== color schemes ==="
ls "$R/usr/share/color-schemes/" | head -20
echo "=== kubuntu default applets? ==="
find "$R/usr/share/plasma" -name '*.js' -path '*layout*' | head
echo "=== look and feel breezedark ==="
cat "$R/usr/share/plasma/look-and-feel/org.kde.breezedark.desktop/contents/defaults"
echo "=== startplasma ==="
ls "$R/usr/bin/" | grep -i 'startplasma\|plasma-apply' | head
echo "=== live casper systemd ==="
ls "$R/etc/systemd/system/" | grep -i 'casper\|live\|sddm' | head
ls "$R/lib/systemd/system/" | grep -i 'casper\|live\|sddm\|waydroid' | head
echo "=== casper autologin config ==="
grep -rn 'autologin' "$R/etc/casper.conf" "$R"/usr/share/initramfs-tools/scripts/casper* 2>/dev/null | head -5
ls "$R/etc/sddm.conf.d/"
echo "=== check /etc/sddm.conf content in calamares settings pkg ==="
ls "$R/usr/share/calamares/branding/default" 2>/dev/null | head
echo "=== locale config ==="
cat "$R/etc/default/locale"; grep -n 'LANG' "$R/etc/environment" | head -3
echo "=== user setup: live user in passwd ==="
grep -E 'ubuntu|kubuntu|1000' "$R/etc/passwd" | head