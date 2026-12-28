#!/bin/bash
R=/root/qianyu-build/rootfs
IT=/root/qianyu-build/iso_tree
echo "== os-release =="; head -8 "$R/usr/lib/os-release"
echo "== qianyu bin =="; ls -la "$R/usr/bin/qianyu" "$R/usr/bin/qianyu-waydroid-ui"; ls "$R/etc/qianyu/" "$R/etc/qianyu/modules/"
echo "== perms =="; stat -c '%a %n' "$R/etc/sudoers.d/90-qianyu-nopasswd" "$R/etc/polkit-1/rules.d/49-qianyu-nopasswd.rules" "$R/usr/bin/qianyu" "$R/etc/qianyu/modules/00-branding.sh"
echo "== systemd =="; ls -la "$R/etc/systemd/system/multi-user.target.wants/" | grep qianyu
echo "== skel =="; find "$R/etc/skel" -maxdepth 4 | head -30
echo "== docs =="; ls -la "$R/usr/share/qianyu/docs/"; ls -la "$R/usr/share/doc/qianyu"
echo "== crlf check =="; grep -rlI $'\r' "$R/etc/qianyu" "$R/usr/bin/qianyu" "$R/etc/skel" 2>/dev/null | head -5; echo "(empty means ok)"
echo "== bash syntax check =="; for f in "$R/usr/bin/qianyu" "$R/usr/bin/qianyu-waydroid-ui" "$R/usr/lib/qianyu/"*.sh "$R/etc/qianyu/modules/"*.sh; do bash -n "$f" && echo "OK $f" || echo "SYNTAX_ERR $f"; done
echo "== json check =="; python3 -c "import json;json.load(open('$R/etc/qianyu/manifest.json'));json.load(open('$R/usr/share/plasma/look-and-feel/org.qianyu.win11/metadata.json'));print('JSON OK')"
echo "== grub.cfg =="; head -20 "$IT/boot/grub/grub.cfg"
echo "== firefox policies =="; python3 -c "import json;print(json.load(open('$R/etc/firefox/policies/policies.json'))['policies']['Homepage'])"
echo "== desktop files categories =="; grep -h '^Categories' "$R"/usr/share/applications/qianyu-*.desktop "$R"/etc/skel/Desktop/*.desktop
echo "== wine desktop / mime =="; ls "$R/usr/share/applications/wine.desktop" "$R/usr/share/applications/firefox.desktop" 2>&1
echo "== fcitx autostart =="; ls "$R/etc/xdg/autostart/" | grep -i fcitx
echo "== etc/environment =="; cat "$R/etc/environment"