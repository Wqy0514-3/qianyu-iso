cat /root/qianyu-build/scripts/dl-waydroid.sh 2>/dev/null || cat /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/scripts/dl-waydroid.sh
echo "== log =="; cat /root/qianyu-build/wd-img/dl_system.log 2>/dev/null
echo "== ps =="; ps aux | grep -E 'wget|curl' | grep -v grep
ls -la /root/qianyu-build/wd-img/
sleep 5; ls -la /root/qianyu-build/wd-img/