#!/bin/bash
# 下载 Waydroid 及其依赖源码（在 WSL Debian 上执行，仅作为下载缓存）
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/dl
mkdir -p "$D"; cd "$D"
get() { # name url
  local n="$1" u="$2"
  if [ -s "$n" ]; then echo "HAVE $n $(stat -c %s "$n")"; return 0; fi
  echo "GET $n <- $u"
  curl -fL --retry 3 --retry-delay 2 --max-time 300 -C - -o "$n.part" "$u" && mv "$n.part" "$n" && echo "OK $n $(stat -c %s "$n")" || echo "FAIL $n"
}
get libglibutil-1.0.83.tar.gz "https://codeload.github.com/sailfishos/libglibutil/tar.gz/refs/tags/1.0.83"
get libgbinder-1.1.57.tar.gz "https://codeload.github.com/mer-hybris/libgbinder/tar.gz/refs/tags/1.1.57"
get libgbinder-radio-1.6.7.tar.gz "https://codeload.github.com/mer-hybris/libgbinder-radio/tar.gz/refs/tags/1.6.7"
get waydroid-1.6.3.tar.gz "https://codeload.github.com/waydroid/waydroid/tar.gz/refs/tags/1.6.3"
get gbinder-python.tar.gz "https://codeload.github.com/waydroid/gbinder-python/tar.gz/refs/heads/master"
get Cython-3.0.11.tar.gz "https://files.pythonhosted.org/packages/source/C/Cython/Cython-3.0.11.tar.gz"
get dbus-python-1.5.1.tar.gz "https://files.pythonhosted.org/packages/source/d/dbus-python/dbus-python-1.5.1.tar.gz"
get iptables-1.8.11.tar.xz "https://www.netfilter.org/projects/iptables/files/iptables-1.8.11.tar.xz"
get lxc-6.0.6.tar.gz "https://github.com/lxc/lxc/releases/download/v6.0.6/lxc-6.0.6.tar.gz"
get libseccomp-2.6.2.tar.gz "https://github.com/seccomp/libseccomp/releases/download/v2.6.2/libseccomp-2.6.2.tar.gz"
ls -la "$D"
echo SRCDL-DONE