#!/bin/bash
python3 - <<'PY'
import json, urllib.request
u="https://mirrors.tuna.tsinghua.edu.cn/fdroid/repo/index-v1.json"
d=json.load(urllib.request.urlopen(u, timeout=60))
pkgs=d.get("packages",{})
for name, vers in pkgs.items():
    if any(k in name.lower() for k in ["torch","flash","qr","barcode","camera","clock","timer","notes","calc"]):
        v=sorted(vers, key=lambda x: x.get("versionCode",0))[-1]
        size=v.get("size",0)
        if 300000 < size < 4000000:
            print(size, name, v.get("apkName"), v.get("versionName"))
PY