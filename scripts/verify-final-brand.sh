#!/bin/bash
lsinitramfs /root/qianyu-build/iso_tree/casper/initrd > /tmp/initrd.list
echo "== qianyu theme files in initrd:"
grep -i 'plymouth/themes/qianyu' /tmp/initrd.list
echo "== default.plymouth / plymouthd.conf:"
grep -i 'alternatives/default.plymouth\|etc/plymouth/plymouthd.conf' /tmp/initrd.list
echo "== telemetry leftovers:"
grep -n -A5 'leftovers check' /root/qianyu-build/final-brand.log | head -12
echo "== purged packages:"
grep -i 'Removing ' /root/qianyu-build/final-brand.log | head -20
echo "== theme dir:"
ls -l /root/qianyu-build/rootfs/usr/share/plymouth/themes/qianyu/
echo "== autostart kde connect? :"
ls /root/qianyu-build/rootfs/etc/xdg/autostart/ | grep -iE 'kdeconnect|welcome' || echo NO_KDE_AUTOSTART
echo "== rootfs size:"
du -sh /root/qianyu-build/rootfs