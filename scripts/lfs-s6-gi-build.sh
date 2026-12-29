#!/bin/bash
# 在 LFS chroot 内构建：gobject-introspection 1.86 -> 重编 glib（启用 introspection 生成 typelib）
# -> PyGObject 3.54.5（供 Waydroid 使用 GLib Python 绑定）
exec > /tmp/s4-inner.log 2>&1
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
D=/sources/s6/waydroid/dl
B=/build/gi
mkdir -p "$B"
log() { echo "[$(date +%T)] $*"; }
fail() { echo "[FAIL] $*"; exit 1; }

log "===== [1/3] gobject-introspection 1.86.0"
cd "$B" || fail "cd B"
rm -rf gobject-introspection-1.86.0
tar -xf "$D/gobject-introspection-1.86.0.tar.xz" || fail "解压 gi 失败"
cd gobject-introspection-1.86.0 || fail "cd gi"
meson setup build --prefix=/usr --buildtype=release \
  -Dtests=false -Dcairo=disabled -Ddoctool=disabled -Dgtk_doc=false -Dbuild_introspection_data=false \
  > "$B/gi-setup.log" 2>&1 || { tail -40 "$B/gi-setup.log"; fail "gi meson setup"; }
ninja -C build > "$B/gi-build.log" 2>&1 || { tail -40 "$B/gi-build.log"; fail "gi ninja"; }
ninja -C build install > "$B/gi-install.log" 2>&1 || { tail -40 "$B/gi-install.log"; fail "gi install"; }
g-ir-scanner --version || fail "g-ir-scanner 不可用"
g-ir-compiler --version || fail "g-ir-compiler 不可用"
pkg-config --modversion gobject-introspection-1.0 || fail "gobject-introspection-1.0.pc 缺失"

log "===== [2/3] 重编 glib 2.90.3（启用 introspection，安装 .gir/.typelib）"
cd "$B" || fail "cd B"
rm -rf glib-2.90.3 glib-build
tar -xf /sources/s5/glib.tar.xz || fail "解压 glib 失败"
cd glib-2.90.3 || fail "cd glib"
meson setup "$B/glib-build" --prefix=/usr --buildtype=release \
  -Dtests=false -Dinstalled_tests=false -Dintrospection=enabled -Dman-pages=disabled \
  -Ddocumentation=false -Dnls=enabled -Dglib_debug=disabled -Dselinux=disabled \
  -Dxattr=true -Dlibmount=enabled -Dlibelf=enabled \
  > "$B/glib-setup.log" 2>&1 || { tail -50 "$B/glib-setup.log"; fail "glib meson setup"; }
ninja -C "$B/glib-build" > "$B/glib-build.log" 2>&1 || { tail -60 "$B/glib-build.log"; fail "glib ninja"; }
ninja -C "$B/glib-build" install > "$B/glib-install.log" 2>&1 || { tail -40 "$B/glib-install.log"; fail "glib install"; }
ls -l /usr/lib/girepository-1.0/ 2>&1 | head -30
for t in GLib-2.0 GObject-2.0 Gio-2.0; do
  [ -f "/usr/lib/girepository-1.0/$t.typelib" ] || fail "缺少 $t.typelib"
done
ldconfig

log "===== [3/3] PyGObject 3.54.5"
cd "$B" || fail "cd B"
rm -rf pygobject-3.54.5 pyg-build
tar -xzf "$D/pygobject-3.54.5.tar.gz" || fail "解压 pygobject 失败"
cd pygobject-3.54.5 || fail "cd pygobject"
meson setup "$B/pyg-build" --prefix=/usr --buildtype=release -Dtests=false -Dpycairo=disabled \
  > "$B/pyg-setup.log" 2>&1 || { tail -50 "$B/pyg-setup.log"; fail "pyg object meson setup"; }
ninja -C "$B/pyg-build" > "$B/pyg-build.log" 2>&1 || { tail -60 "$B/pyg-build.log"; fail "pygobject ninja"; }
ninja -C "$B/pyg-build" install > "$B/pyg-install.log" 2>&1 || { tail -40 "$B/pyg-install.log"; fail "pygobject install"; }
ldconfig

log "===== 验证"
python3 - <<'PY'
import gi
print("gi 模块路径:", gi.__file__)
from gi.repository import GLib, GObject, Gio
print("GLib 版本:", GLib.MAJOR_VERSION, GLib.MINOR_VERSION, GLib.MICRO_VERSION)
loop = GLib.MainLoop()
print("MainLoop:", loop, "idle_add:", GLib.idle_add, "KeyFile:", GLib.KeyFile, "PRIORITY_HIGH:", GLib.PRIORITY_HIGH)
kf = GLib.KeyFile()
print("unix_signal_add:", GLib.unix_signal_add)
PY
[ $? -eq 0 ] || fail "python3 gi 导入测试失败"
/usr/bin/waydroid --version 2>&1 | head -3
/usr/bin/waydroid status 2>&1 | head -5
echo "===== GI-PYGOBJECT-DONE"
echo "GI-PYGOBJECT-DONE" > /tmp/ch8-gi.done