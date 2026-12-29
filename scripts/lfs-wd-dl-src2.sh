#!/bin/bash
set -u
D=/root/qianyu-lfs/sources/s6/waydroid/dl
cd "$D"
clone() { # name url tag
  local n="$1" u="$2" t="$3"
  if [ -d "$n/.git" ]; then echo "HAVE-REPO $n"; return 0; fi
  rm -rf "$n"
  echo "CLONE $n $t"
  git clone -q --depth 1 --branch "$t" "$u" "$n" && echo "OK-REPO $n" || echo "FAIL-REPO $n"
}
clone libglibutil https://github.com/sailfishos/libglibutil.git 1.0.83 &
clone libgbinder https://github.com/mer-hybris/libgbinder.git 1.1.57 &
clone libgbinder-radio https://github.com/mer-hybris/libgbinder-radio.git 1.6.7 &
clone waydroid https://github.com/waydroid/waydroid.git 1.6.3 &
clone gbinder-python https://github.com/waydroid/gbinder-python.git master &
wait
for x in libglibutil libgbinder libgbinder-radio waydroid gbinder-python; do
  if [ -d "$x" ]; then tar -czf "$x-src.tar.gz" --exclude=.git "$x" && mv -f "$x-src.tar.gz" "$x.tgz.tmp" 2>/dev/null; fi
done
# 归档为统一 tar.gz，便于 chroot 解包
for x in libglibutil libgbinder libgbinder-radio waydroid gbinder-python; do
  [ -d "$x" ] && tar -czf "$x-src.tar.gz" --exclude=.git -C "$D" "$x" && rm -rf "$x"
done
get() { local n="$1" u="$2"; [ -s "$n" ] && { echo "HAVE $n"; return; }; curl -fsSL --retry 3 --max-time 300 -o "$n.part" "$u" && mv "$n.part" "$n" && echo "OK $n $(stat -c %s "$n")" || echo "FAIL $n"; }
get Cython-3.0.11.tar.gz "https://files.pythonhosted.org/packages/84/4d/b720d6000f4ca77f030bd70f12550820f0766b568e43f11af7f7ad9061aa/cython-3.0.11.tar.gz"
get dbus-python-1.5.1.tar.gz "https://files.pythonhosted.org/packages/f3/cc/23f24bc7cbfec3a0ab508b7e11bc98837d77a91445d5f666a8545353a147/dbus_python-1.5.1.tar.gz"
ls -la "$D"
echo SRC2-DONE