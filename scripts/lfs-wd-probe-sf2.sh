#!/bin/bash
P="images/system/lineage/waydroid_x86_64/lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip"
for m in jaist nchc zenlayer yer webdev liquidtelecom tenet ufpr cfhcable superbiz zomro deac-fra dub2 freefr garr heanet ignum kumisystems netcologne ovh puzzle sunet swissbelhost waix altushost-swe porsche managedway; do
  U="https://$m.dl.sourceforge.net/project/waydroid/$P"
  r=$(curl -s -o /dev/null --max-time 6 -r 0-2000000 -w "%{http_code} %{size_download} %{speed_download}" -L "$U" 2>/dev/null)
  echo "$m -> $r"
done