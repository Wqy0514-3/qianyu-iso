#!/bin/bash
# 用途：qianyu 的 LFS 环境与上游 Waydroid 的两处兼容性修补（幂等）：
# 1) liblxc 未启用 AppArmor（无 libapparmor），但 Waydroid 的 LXC 配置模板 config_3 里带有
#    `lxc.apparmor.profile = unconfined`，会让 lxc-start 解析配置直接失败；
# 2) 系统未安装 PulseAudio（无 /run/user/0/pulse/native），Waydroid 仍会把不存在的
#    pulse socket 写进 LXC 挂载项，导致 lxc-start 挂载失败；
#    改为仅当 pulse socket 实际存在时才挂载。
set -e
ROOT="${1:-/root/qianyu-lfs/lfs}"

# ── 1) 去掉 AppArmor 配置行 ──
f="$ROOT/usr/lib/waydroid/data/configs/config_3"
if [ -f "$f" ]; then
  sed -i -E '/^[[:space:]]*lxc\.(aa_profile|apparmor\.profile)/d' "$f"
  echo "已处理 $f"
else
  echo "未找到 $f"
fi
for s in "$ROOT"/build/waydroid*/data/configs/config_3; do
  [ -f "$s" ] && sed -i -E '/^[[:space:]]*lxc\.(aa_profile|apparmor\.profile)/d' "$s"
done

# ── 2) PulseAudio socket 不存在时跳过挂载 ──
python3 - "$ROOT" <<'PYEOF'
import sys, os
root = sys.argv[1]
paths = []
for base in [root + "/usr/lib/waydroid/tools/helpers/lxc.py"]:
    if os.path.isfile(base):
        paths.append(base)
bd = os.path.join(root, "build")
if os.path.isdir(bd):
    for d in os.listdir(bd):
        if d.startswith("waydroid"):
            for dirpath, _, files in os.walk(os.path.join(bd, d)):
                if "lxc.py" in files and dirpath.endswith("helpers"):
                    paths.append(os.path.join(dirpath, "lxc.py"))
old = "    make_entry(pulse_host_socket, pulse_container_socket[1:])"
new = "    if os.path.exists(pulse_host_socket):\n        make_entry(pulse_host_socket, pulse_container_socket[1:])"
for p in paths:
    try:
        s = open(p, encoding="utf-8").read()
    except Exception as e:
        print("读取失败", p, e); continue
    if old in s:
        s = s.replace(old, new, 1)
        open(p, "w", encoding="utf-8").write(s)
        print("已修补 pulse 挂载判断:", p)
    elif new in s:
        print("已是最新:", p)
    else:
        print("未匹配到目标行:", p)
PYEOF
exit 0