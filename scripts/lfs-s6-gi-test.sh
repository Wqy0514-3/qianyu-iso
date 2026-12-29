#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
cd /root
set -x
python3 -c "from gi.repository import GLib, GObject, Gio; print('GLib', GLib.MAJOR_VERSION, GLib.MINOR_VERSION)"
python3 -c "import dbus; print('dbus-python', dbus.__version__)"
python3 -c "import gbinder; print('gbinder ok')"
python3 -c "
import sys; sys.path.insert(0,'/usr/lib/waydroid')
import tools
from tools.actions import initializer, container_manager, session_manager, app_manager
from tools.interfaces import IPlatform, IStatusBarService
print('waydroid modules import ok')
"
/usr/bin/waydroid --version
echo "version rc=$?"
timeout 10 /usr/bin/waydroid status 2>&1 | head -12
echo "status rc=$?"
set +x
echo "GI-PY-TEST-DONE"