#!/bin/bash
python3 - <<'EOF'
import json,urllib.request
for pkg,ver in [("Cython","3.0.11"),("dbus-python","1.5.1")]:
    try:
        d=json.load(urllib.request.urlopen(f"https://pypi.org/pypi/{pkg}/{ver}/json",timeout=30))
        for u in d["urls"]:
            if u["packagetype"]=="sdist": print(pkg, u["url"], u["size"])
    except Exception as e: print(pkg,"ERR",e)
EOF
for u in "https://gitlab.freedesktop.org/dbus/dbus-python/-/archive/dbus-python-1.5.1/dbus-python-dbus-python-1.5.1.tar.gz" "https://github.com/cython/cython/archive/refs/tags/3.0.11.tar.gz"; do
  echo "$u -> $(curl -sIL --max-time 25 "$u" | grep -E '^HTTP/' | tail -1)"
done