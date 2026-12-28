echo "== dns =="
getent hosts ota.waydroid.ink || echo "dns fail"
getent hosts sourceforge.net | head -2
echo "== probe urls =="
for u in https://ota.waydroid.ink/api/v1/system https://sourceforge.net/projects/waydroid/files/images/ https://downloads.sourceforge.net/project/waydroid/images/ https://raw.githubusercontent.com/waydroid/waydroid/main/README.md https://mirrors.tuna.tsinghua.edu.cn/; do
  code=$(wget -S --spider -T 12 -t 1 "$u" 2>&1 | grep -m1 -E 'HTTP/|ERROR|failed' | tr -d '\r')
  echo "$u => $code"
done