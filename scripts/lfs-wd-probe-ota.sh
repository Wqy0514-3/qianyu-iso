#!/bin/bash
grep -rnE 'ota|OTA|waydro\.id|sourceforge' /tmp/wdx/waydroid/tools/config/__init__.py | head -20
echo "=== OTA JSON ==="
for u in "https://ota.waydro.id/system/lineage/waydroid_x86_64/VANILLA" "https://ota.waydro.id/vendor/waydroid_x86_64/MAINLINE"; do
  echo "-- $u"
  curl -s --max-time 25 "$u" | head -c 900; echo
done
echo "=== Try github search for images ==="
curl -s --max-time 20 "https://api.github.com/search/repositories?q=waydroid+system+image+lineage&per_page=5" | python3 -c "import json,sys; d=json.load(sys.stdin); print([(x['full_name'],x['size']) for x in d.get('items',[])])" 2>&1