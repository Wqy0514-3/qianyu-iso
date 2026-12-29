#!/bin/bash
echo "== pyproject =="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/1.6.3/pyproject.toml" | head -60
echo "== Makefile =="
curl -s --max-time 20 "https://raw.githubusercontent.com/waydroid/waydroid/1.6.3/Makefile" | head -80
echo "== tree =="
curl -s --max-time 20 "https://api.github.com/repos/waydroid/waydroid/git/trees/1.6.3?recursive=1" | python3 -c "import json,sys; d=json.load(sys.stdin); print('\n'.join(x['path'] for x in d.get('tree',[]) if x['type']=='blob')[:4000])" 2>&1