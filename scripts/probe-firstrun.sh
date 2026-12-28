#!/bin/bash
R=/root/qianyu-build/rootfs
echo "== xdg autostart (welcome/kde related)"
ls $R/etc/xdg/autostart/ | grep -Ei 'welcome|kubuntu|plasma-welcome|kdeconnect|userfeedback|apport|whoopsie|ubuntu' | tr '\n' ' '; echo
echo "== skel autostart"
ls -la $R/etc/skel/.config/autostart/ 2>/dev/null
echo "== update-motd.d"
ls -la $R/etc/update-motd.d/ 2>/dev/null
echo "== motd"
head -12 $R/etc/motd 2>/dev/null
echo "== firefox policies"
cat $R/etc/firefox/policies/policies.json 2>/dev/null | head -60
echo "== rdepends kuserfeedback / kdeconnect / plasma-welcome"
for p in libkuserfeedbackcore1 libkuserfeedbackwidgets1; do echo "-- $p"; chroot $R apt-cache rdepends --installed --no-recommends --no-suggests $p 2>/dev/null | tail -n +3 | tr '\n' ' '; echo; done
echo "== notify tools"
ls $R/usr/bin/ | grep -E '^(kdialog|notify-send|qdbus|qdbus-qt5|zenity)$' | tr '\n' ' '; echo
echo "== firstlogin script"
cat $R/usr/lib/qianyu/qianyu-firstlogin.sh
echo "== base.iso size"
stat -c %s /root/qianyu-build/base.iso