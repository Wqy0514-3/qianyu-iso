#!/bin/bash
echo "== NSS =="
html=$(curl -sL -m 25 https://ftp.mozilla.org/pub/security/nss/releases/)
printf '%s\n' "$html" | grep -oE 'NSS_[0-9_]+_RTM' | sort -uV | tail -5
echo "== NSPR =="
html=$(curl -sL -m 25 https://ftp.mozilla.org/pub/nspr/releases/)
printf '%s\n' "$html" | grep -oE 'v4\.[0-9]+' | sort -uV | tail -3
echo "== FIREFOX ESR =="
html=$(curl -sL -m 25 https://ftp.mozilla.org/pub/firefox/releases/)
printf '%s\n' "$html" | grep -oE 'href="[0-9.]+esr/"' | sed 's/href="//;s/"//' | sort -uV | tail -5
echo "== FIREFOX latest =="
printf '%s\n' "$html" | grep -oE 'href="[0-9]+\.[0-9.]+/"' | sed 's/href="//;s/"//' | sort -uV | tail -4
echo "== xutils-dev =="
curl -sL -m 25 https://mirrors.tuna.tsinghua.edu.cn/debian/pool/main/x/xutils-dev/ | grep -oE 'xutils-dev_[^"]+_amd64\.deb' | sort -uV | tail -2