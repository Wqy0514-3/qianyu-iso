#!/bin/bash
set -e
D=/root/qianyu-lfs/sources/s6/waydroid/apk
mkdir -p "$D"
cd "$D"
for a in com.darkempire78.opencalculator_53.apk org.jpi59.ethicqrscanner_4.apk; do
  echo "== $a"
  curl -fL --max-time 180 -o "$a" "https://mirrors.tuna.tsinghua.edu.cn/fdroid/repo/$a" && ls -l "$a"
done
python3 - <<'PY'
import zipfile
for a in ["com.darkempire78.opencalculator_53.apk","org.jpi59.ethicqrscanner_4.apk"]:
    z=zipfile.ZipFile("/root/qianyu-lfs/sources/s6/waydroid/apk/"+a)
    print(a, [(i.filename,i.file_size) for i in z.infolist() if i.filename in ("AndroidManifest.xml","resources.arsc")])
    print(z.read("AndroidManifest.xml")[:24].hex())
PY