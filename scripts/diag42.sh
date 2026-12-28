B=/root/qianyu-build
echo "== build-in-wsl.sh 150-200 =="; sed -n 150,200p $B/scripts/build-in-wsl.sh
echo "== final-rebuild2 =="; cat $B/scripts/final-rebuild2-in-wsl.sh 2>/dev/null || ls $B/scripts/
echo "== iso_tree grub =="; grep -rn "1\.0\|QIANYU" $B/iso_tree/boot/grub/grub.cfg $B/iso_tree/boot/grub/loopback.cfg $B/iso_tree/.disk/info 2>/dev/null
echo "== iso_tree tree =="; ls $B/iso_tree $B/iso_tree/.disk 2>/dev/null