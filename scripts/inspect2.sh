#!/bin/bash
R=/root/qianyu-build/rootfs
B=/root/qianyu-build
echo "=== squashfs.info ==="; head -25 "$B/squashfs.info"
echo "=== os-release ==="; ls -la "$R/etc/os-release" "$R/usr/lib/os-release" 2>/dev/null; head -6 "$R/usr/lib/os-release" 2>/dev/null
echo "=== kernel modules ==="; ls "$R/lib/modules"; find "$R/lib/modules" -name 'binder_linux*.ko*' | head
echo "=== kernel pkgs ==="; ls "$R/var/lib/dpkg/info/" | grep -E '^linux-(image|modules)' | head -20
echo "=== snap ==="; ls -d "$R/snap" "$R/var/lib/snapd" "$R/var/lib/snapd/seed" 2>/dev/null; ls "$R/var/lib/snapd/seed/snaps" 2>/dev/null; grep -n 'snap' "$R/var/lib/snapd/seed/seed.yaml" 2>/dev/null | head -8
echo "=== plasma ==="; ls "$R/usr/share/plasma/look-and-feel/" 2>/dev/null; ls "$R/usr/share/plasma/shells/" 2>/dev/null; ls "$R/usr/share/plasma/layout-templates/" 2>/dev/null
echo "=== sddm ==="; ls "$R/etc/sddm.conf.d/" 2>/dev/null; cat "$R/etc/sddm.conf.d/"*.conf 2>/dev/null | head -40; ls "$R/usr/share/sddm/themes/" 2>/dev/null; grep -n 'Current' "$R/usr/share/sddm/themes/breeze/theme.conf" 2>/dev/null | head
echo "=== sessions ==="; ls "$R/usr/share/wayland-sessions/" "$R/usr/share/xsessions/" 2>/dev/null
echo "=== calamares ==="; ls "$R/etc/calamares/" 2>/dev/null; ls "$R/etc/calamares/branding/" "$R/usr/share/calamares/branding/" 2>/dev/null
echo "=== skel ==="; ls -la "$R/etc/skel/" | head -20; ls -la "$R/etc/skel/.config" 2>/dev/null | head -20
echo "=== live user ==="; grep -rn 'USERNAME\|LIVE_USER\|user-name' "$R/etc/casper.conf" "$R/usr/share/casper" 2>/dev/null | head -10; cat "$R/etc/casper.conf" 2>/dev/null | grep -v '^#'
echo "=== apt sources ==="; cat "$R/etc/apt/sources.list.d/ubuntu.sources" 2>/dev/null | head -20
echo "=== sudoers ==="; ls "$R/etc/sudoers.d/" 2>/dev/null
echo "=== firefox / snap pkgs ==="; grep -E '^(firefox|snapd|kubuntu-desktop|plasma-desktop|plasma-workspace|sddm|fcitx5|wine|waydroid|calamares)' "$R/var/lib/dpkg/status" | head -20
echo "=== home ==="; ls "$R/home" 2>/dev/null; ls "$R/root" 2>/dev/null | head
echo "=== default appletsrc (in root home?) ==="; find "$R" -maxdepth 4 -name 'plasma-org.kde.plasma.desktop-appletsrc' 2>/dev/null | head
echo "=== wallpapers ==="; ls "$R/usr/share/wallpapers/" | head -20
echo "=== sddm theme conf ==="; ls "$R/usr/share/sddm/themes/"*/ 2>/dev/null | head -20
echo "=== systemd default target ==="; ls "$R/etc/systemd/system/default.target" 2>/dev/null; readlink "$R/etc/systemd/system/display-manager.service" 2>/dev/null
echo "=== locale ==="; cat "$R/etc/default/locale" 2>/dev/null; grep -rn '^LANG' "$R/etc/environment" 2>/dev/null
echo "=== im-config ==="; cat "$R/etc/default/im-config" 2>/dev/null | grep -v '^#'
echo "=== calamares branding kubuntu ==="; find "$R/etc/calamares" "$R/usr/share/calamares" -maxdepth 3 2>/dev/null | head -30
echo "=== showtime ==="; df -h "$R" | tail -1