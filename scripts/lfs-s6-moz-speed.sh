#!/bin/bash
try() {
  printf '%-70s ' "$2"
  curl -sL -m 20 -r 0-1048575 -o /dev/null -w '%{http_code} %{size_download}B %{speed_download}B/s\n' "$2" || echo fail
}
echo "== NSS =="
try gh-nss https://github.com/nss-dev/nss/archive/refs/tags/NSS_3_135_RTM.tar.gz
try moz-nss https://ftp.mozilla.org/pub/security/nss/releases/NSS_3_135_RTM/src/nss-3.135.tar.gz
echo "== NSPR =="
try gh-nspr https://github.com/nss-dev/nspr/archive/refs/tags/NSPR_4_41_RTM.tar.gz
try moz-nspr https://ftp.mozilla.org/pub/nspr/releases/v4.41/src/nspr-4.41.tar.gz
echo "== Firefox =="
try cdn-ff https://download-installer.cdn.mozilla.net/pub/firefox/releases/140.6.0esr/linux-x86_64/en-US/firefox-140.6.0esr.tar.xz
try ftp-ff https://ftp.mozilla.org/pub/firefox/releases/140.6.0esr/linux-x86_64/en-US/firefox-140.6.0esr.tar.xz