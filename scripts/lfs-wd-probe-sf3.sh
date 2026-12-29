#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/dl
mkdir -p /tmp/wdx && tar -xzf $D/waydroid-src.tar.gz -C /tmp/wdx
echo "=== initializer urls ==="
grep -nE 'http|url|sourceforge|ota\.waydro|download' /tmp/wdx/waydroid/tools/actions/initializer.py | head -50
echo "=== images helper ==="
sed -n 1,80p /tmp/wdx/waydroid/tools/helpers/images.py
echo "=== parallel sf test ==="
python3 - <<'EOF'
import urllib.request, threading, time
U="https://phoenixnap.dl.sourceforge.net/project/waydroid/images/system/lineage/waydroid_x86_64/lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip"
got=[0]*8
def worker(i):
    req=urllib.request.Request(U, headers={"Range":f"bytes={i*1000000}-{i*1000000+999999}"})
    try:
        with urllib.request.urlopen(req, timeout=25) as r:
            while True:
                b=r.read(65536)
                if not b: break
                got[i]+=len(b)
    except Exception as e:
        pass
t0=time.time()
ts=[threading.Thread(target=worker,args=(i,)) for i in range(8)]
[t.start() for t in ts]; [t.join() for t in ts]
dt=time.time()-t0
print("parallel8:", sum(got), "bytes in %.1fs"%dt, "%.1f KB/s"%(sum(got)/dt/1024), got)
EOF