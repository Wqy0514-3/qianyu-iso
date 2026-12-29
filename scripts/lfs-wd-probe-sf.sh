#!/bin/bash
D=/root/qianyu-lfs/sources/s6/waydroid/img
echo "=== log tail ==="; tail -c 600 $D/dl_system.zip.log | tr '\r' '\n' | tail -4
echo "=== size ==="; ls -la $D/system.zip
P="images/system/lineage/waydroid_x86_64/lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip"
for m in master.dl downloads netix.dl phoenixnap.dl astuteinternet.dl excellmedia.dl gigenet.dl versaweb.dl cytranet.dl; do
  U="https://$m.sourceforge.net/project/waydroid/$P"
  r=$(curl -s -o /dev/null --max-time 12 -r 0-3000000 -w "%{http_code} %{size_download} %{speed_download}" -L "$U")
  echo "$m -> $r"
done
echo "=== ota ==="
curl -sI --max-time 15 "https://ota.waydro.id/system/lineage/waydroid_x86_64/VANILLA" | grep -iE 'HTTP/|location|content-type' | head -5
curl -s --max-time 15 "https://ota.waydro.id/system/lineage/waydroid_x86_64/VANILLA" | head -c 300; echo