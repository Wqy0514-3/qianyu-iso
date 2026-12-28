cd /tmp
SYS=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
for M in master.dl.sourceforge.net netix.dl.sourceforge.net nchc.dl.sourceforge.net twds.dl.sourceforge.net; do
  rm -f sp.part
  timeout 9 wget -q -O sp.part -T 10 "https://$M/project/waydroid/images/system/lineage/waydroid_x86_64/$SYS" 2>/dev/null
  echo "$M -> $(stat -c %s sp.part 2>/dev/null) bytes in 9s"
done
rm -f sp.part