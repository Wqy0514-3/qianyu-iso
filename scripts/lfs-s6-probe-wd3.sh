L=/root/qianyu-lfs/lfs
ls $L/boot 2>/dev/null
find /root/qianyu-lfs -maxdepth 4 -name ".config" -o -maxdepth 4 -name "config-*" 2>/dev/null | head
find $L -maxdepth 3 -name "linux*" 2>/dev/null | head
