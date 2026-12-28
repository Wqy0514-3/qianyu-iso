R=/root/qianyu-build/rootfs
echo "== do_start =="; sed -n 150,260p $R/usr/lib/waydroid/tools/actions/container_manager.py
echo "== make_base_props =="; sed -n 224,300p $R/usr/lib/waydroid/tools/helpers/lxc.py
echo "== chroot proc? =="; ls $R/proc/filesystems 2>/dev/null | head -2; ls $R/dev/ | head