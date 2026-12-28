#!/bin/bash
L=/root/qianyu-lfs/lfs
for f in usr/bin/openssl usr/bin/python3.12 usr/bin/grub-mkimage usr/bin/curl usr/bin/gcc usr/bin/g++ usr/sbin/ifconfig usr/bin/make usr/bin/awk usr/bin/vim.basic usr/bin/bash usr/bin/perl usr/lib/systemd/systemd usr/bin/wine usr/bin/firefox; do
  if [ -e "$L/$f" ]; then
    printf 'OK   %s (%s)\n' "$f" "$(stat -c %s "$L/$f")"
  else
    printf 'MISS %s\n' "$f"
  fi
done
du -sh "$L"
ls "$L/etc" | tr '\n' ' '; echo