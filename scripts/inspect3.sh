#!/bin/bash
R=/root/qianyu-build/rootfs
echo "=== wayland session files ==="
ls -la "$R/usr/share/wayland-sessions/" 2>&1
grep -l 'plasma' "$R"/usr/share/wayland-sessions/* 2>/dev/null
ls "$R/usr/lib/x86_64-linux-gnu/libkwin*.so*" 2>/dev/null | head -3
dpkg-query --root="$R" -W -f='${Package} ${Version} ${Status}\n' 2>/dev/null | grep -E '^(plasma-workspace|plasma-desktop|kwin-x11|kwin-wayland|plasma-workspace-wayland|sddm|kubuntu-desktop|firefox|snapd|calamares|fcitx5|wine|waydroid|xwayland|weston) ' | head -30
echo "=== dpkg status method2 ==="
grep -E '^Package: (plasma-workspace|plasma-desktop|kwin-x11|kwin-wayland|plasma-workspace-wayland|sddm|kubuntu-desktop|firefox|snapd|calamares|xwayland|weston)$' -A1 "$R/var/lib/dpkg/status" | head -40
echo "=== sddm confs ==="
for f in "$R"/etc/sddm.conf.d/*.conf; do echo "--- $f"; cat "$f"; done
echo "=== sddm theme kubuntu ==="
ls "$R/usr/share/sddm/themes/kubuntu/"
cat "$R/usr/share/sddm/themes/kubuntu/theme.conf" 2>/dev/null
echo "=== sddm themes conf ==="
for f in "$R"/usr/share/sddm/themes/*/theme.conf; do echo "--- $f"; cat "$f"; done
echo "=== calamares branding files ==="
ls -la "$R/etc/calamares/branding/kubuntu/"
echo "--- branding.desc"
cat "$R/etc/calamares/branding/kubuntu/branding.desc"
echo "--- settings.conf"
cat "$R/etc/calamares/settings.conf"
echo "=== calamares users/displaymanager ==="
cat "$R/etc/calamares/modules/users.conf" | head -40
cat "$R/etc/calamares/modules/displaymanager.conf" 2>/dev/null | head -40
echo "=== calamares unpackfs ==="
cat "$R/etc/calamares/modules/unpackfs.conf" 2>/dev/null | head -20
cat "$R/etc/calamares/modules/packages.conf" 2>/dev/null | head -30
echo "=== plasma template defaultPanel ==="
ls "$R/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/"
cat "$R/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js"
echo "=== kubuntu template ==="
cat "$R/usr/share/plasma/layout-templates/org.kubuntu.desktop.defaultPanel/contents/layout.js" 2>/dev/null
echo "=== look and feel kubuntu defaults ==="
ls "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop/"; cat "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop/metadata.json" 2>/dev/null | head -30; cat "$R/usr/share/plasma/look-and-feel/org.kubuntu.desktop/contents/defaults" 2>/dev/null
echo "=== root home config ==="
ls -la "$R/root" "$R/root/.config" 2>/dev/null | head -20
echo "=== etc/skel hidden ==="
find "$R/etc/skel" -maxdepth 3 | head -20
echo "=== casper live autologin ==="
cat "$R/usr/share/xsessions/kubuntu-live-environment.desktop"
grep -rn 'autologin\|Autologin' "$R/etc/sddm.conf" "$R/etc/sddm.conf.d" "$R/lib/systemd/system/sddm.service" "$R/usr/lib/tmpfiles.d" 2>/dev/null | head
ls "$R/etc/systemd/system/" | grep -i sddm
echo "=== live session script ==="
ls "$R/usr/share/kubuntu-live-environment"* 2>/dev/null; find "$R/usr" -maxdepth 3 -name '*live*' 2>/dev/null | grep -i kubuntu | head
echo "=== hostname ==="
cat "$R/etc/hostname" 2>/dev/null; cat "$R/etc/hosts" | head -5
echo "=== polkit/sudo ==="
ls "$R/etc/sudoers.d/"; grep -n 'sudo' "$R/etc/group" | head -2
echo "=== kernel pkgs ==="
grep -E '^Package: linux-' -A1 "$R/var/lib/dpkg/status" | grep -E 'Package|Version' | head -12