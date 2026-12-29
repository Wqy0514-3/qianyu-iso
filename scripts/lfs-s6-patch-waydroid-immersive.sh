#!/bin/bash
# 用途：qianyu 的 Waydroid 兼容性修补（幂等）：
# 单窗口模式（persist.waydroid.multi_windows=false）下，不设置
# policy_control=immersive.status=* / immersive.full=*，避免每次打开应用都
# 触发显示配置变化与 HWC 显示重连/SurfaceFlinger 热插拔竞态导致图形服务崩溃。
set -e
ROOT="${1:-/root/qianyu-lfs/lfs}"

python3 - "$ROOT" <<'PYEOF'
import sys, os, re
root = sys.argv[1]
paths = [root + "/usr/lib/waydroid/tools/actions/app_manager.py"]
bd = os.path.join(root, "build")
if os.path.isdir(bd):
    for d in os.listdir(bd):
        if d.startswith("waydroid"):
            p = os.path.join(bd, d, "tools", "actions", "app_manager.py")
            if os.path.isfile(p):
                paths.append(p)
pat = re.compile(
    r'(?P<ind>[ \t]*)multiwin = platformService\.getprop\(\n'
    r'[ \t]+"persist\.waydroid\.multi_windows", "false"\)\n'
    r'[ \t]*if multiwin == "false":\n'
    r'[ \t]*platformService\.settingsPutString\(\n'
    r'[ \t]*2, "policy_control", "immersive\.status=\*"\)\n'
    r'(?:[ \t]+#[^\n]*\n)?'
    r'(?:[ \t]*else:\n[ \t]*platformService\.settingsPutString\(\n[ \t]*2, "policy_control", "immersive\.full=\*"\)\n)?'
)
new = ('            # qianyu: 不设置 policy_control（immersive.status/full），\n'
       '            # 避免打开应用时改变显示配置触发 HWC 热插拔与 SurfaceFlinger 崩溃\n')
for p in paths:
    try:
        s = open(p, encoding="utf-8").read()
    except Exception as e:
        print("读取失败", p, e); continue
    s2, n = pat.subn(new, s)
    if n:
        open(p, "w", encoding="utf-8").write(s2)
        print("已修补沉浸策略(%d处): %s" % (n, p))
    elif "不设置 policy_control（immersive.status/full）" in s:
        print("已是最新:", p)
    else:
        print("未匹配到目标行:", p)
PYEOF
exit 0