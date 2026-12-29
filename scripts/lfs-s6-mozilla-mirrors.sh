#!/bin/bash
for base in https://mirrors.tuna.tsinghua.edu.cn/mozilla https://mirrors.ustc.edu.cn/mozilla https://mirrors.aliyun.com/mozilla https://mirror.nju.edu.cn/mozilla https://mirrors.bfsu.edu.cn/mozilla; do
  for v in 140.6.0esr 153.9.0esr 140.0esr; do
    u="$base/firefox/releases/$v/linux-x86_64/en-US/firefox-$v.tar.xz"
    c=$(curl -sIL -m 12 -o /dev/null -w '%{http_code}' "$u")
    [ "$c" = "200" ] && echo "FOUND $c $u"
  done
done
echo "== tuna mozilla root =="
curl -sL -m 15 https://mirrors.tuna.tsinghua.edu.cn/mozilla/ | grep -oE 'href="[^"]+"' | head -20