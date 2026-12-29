#!/bin/bash
# 适配 GLib 2.90：unix_signal_add 迁到 GLibUnix 命名空间（且 signal_add 不可内省），
# 给 Waydroid 源码打兼容补丁：用 ctypes 直接调用 libglib 的 g_unix_signal_add
set -e
LFS=/root/qianyu-lfs/lfs
python3 - "$LFS" <<'PY'
import sys, os, re
lfs = sys.argv[1]
files = [
    "usr/lib/waydroid/tools/interfaces/IPlatform.py",
    "usr/lib/waydroid/tools/interfaces/IStatusBarService.py",
    "usr/lib/waydroid/tools/actions/container_manager.py",
    "usr/lib/waydroid/tools/actions/session_manager.py",
]
block = '''from gi.repository import GLib
# qianyu: GLib 2.90 起 unix_signal_add 不再暴露到 Python，用 ctypes 调 libglib 兼容
try:
    _qy_unix_signal_add = GLib.unix_signal_add
except AttributeError:
    import ctypes as _qy_ct
    _qy_glib = _qy_ct.CDLL("libglib-2.0.so.0")
    _qy_gsf = _qy_ct.CFUNCTYPE(_qy_ct.c_int, _qy_ct.c_void_p)
    _qy_glib.g_unix_signal_add.argtypes = [_qy_ct.c_int, _qy_gsf, _qy_ct.c_void_p]
    _qy_glib.g_unix_signal_add.restype = _qy_ct.c_uint
    _qy_sig_keep = {}
    def _qy_unix_signal_add(priority, signum, cb, data=None):
        def _qy_tramp(_p):
            try:
                cb(data)
            except Exception:
                pass
            return 0
        _c = _qy_gsf(_qy_tramp)
        _qy_sig_keep[int(signum)] = _c
        return _qy_glib.g_unix_signal_add(int(signum), _c, None)
'''
# 旧版本补丁块（GLibUnix.unix_signal_add）替换为新补丁块
old_pat = re.compile(
    r"from gi\.repository import GLib\n"
    r"try:\n"
    r"    _qy_unix_signal_add = GLib\.unix_signal_add\n"
    r"except AttributeError:\n"
    r"    from gi\.repository import GLibUnix as _qy_glibunix\n"
    r"    _qy_unix_signal_add = _qy_glibunix\.unix_signal_add\n"
)
for rel in files:
    p = os.path.join(lfs, rel)
    s = open(p, encoding="utf-8").read()
    m = old_pat.search(s)
    if m:
        s = old_pat.sub(block, s, count=1)
    elif "_qy_glib.g_unix_signal_add" in s:
        print("已是新补丁:", rel)
        continue
    elif "from gi.repository import GLib\n" in s:
        s = s.replace("from gi.repository import GLib\n", block, 1)
    else:
        print("未找到 GLib 导入:", rel)
        sys.exit(1)
    s = s.replace("GLib.unix_signal_add(", "_qy_unix_signal_add(")
    open(p, "w", encoding="utf-8").write(s)
    print("补丁完成:", rel)
PY