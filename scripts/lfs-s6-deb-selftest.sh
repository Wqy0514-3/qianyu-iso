#!/bin/bash
# chroot 内自测：qianyu-deb 安装 / 卸载 hello 软件包
echo "== info =="
/usr/bin/qianyu-deb --info /sources/s6/deb-test/hello.deb
echo "rc_info=$?"
echo "== install =="
/usr/bin/qianyu-deb --cli /sources/s6/deb-test/hello.deb
echo "rc_install=$?"
ls -l /usr/bin/hello 2>&1
echo "== record =="
ls -l /var/lib/qianyu-deb/installed/
head -8 /var/lib/qianyu-deb/installed/hello.list 2>&1
echo "== uninstall =="
/usr/bin/qianyu-deb --uninstall hello
echo "rc_uninstall=$?"
ls -l /usr/bin/hello 2>&1
ls -l /var/lib/qianyu-deb/installed/ 2>&1
