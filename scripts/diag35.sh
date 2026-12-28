R=/root/qianyu-build/rootfs
echo "== drivers.py setupBinderNodes/probeAshmem =="; sed -n 1,140p $R/usr/lib/waydroid/tools/helpers/drivers.py
echo "== lxc.py setup_host_perms/set_lxc_config/make_base_props heads =="; grep -n "def " $R/usr/lib/waydroid/tools/helpers/lxc.py
echo "== host_get =="; grep -n "def host_get" -A 20 $R/usr/lib/waydroid/tools/helpers/props.py