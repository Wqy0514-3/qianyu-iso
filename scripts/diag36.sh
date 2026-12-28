R=/root/qianyu-build/rootfs
echo "== config/load.py =="; cat $R/usr/lib/waydroid/tools/config/load.py
echo "== lxc.py 144-186 =="; sed -n 144,186p $R/usr/lib/waydroid/tools/helpers/lxc.py
echo "== lxc.py 374-401 =="; sed -n 374,401p $R/usr/lib/waydroid/tools/helpers/lxc.py
echo "== container_manager start (1-120) =="; sed -n 1,120p $R/usr/lib/waydroid/tools/actions/container_manager.py