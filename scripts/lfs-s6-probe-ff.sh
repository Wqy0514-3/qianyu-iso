#!/bin/bash
for v in 140.0esr 140.6.0esr 128.0esr 128.9.0esr; do
  for ext in tar.bz2 tar.xz; do
    u="https://ftp.mozilla.org/pub/firefox/releases/$v/linux-x86_64/en-US/firefox-$v.$ext"
    c=$(curl -sI -m 15 -o /dev/null -w '%{http_code} %{size_download}' "$u")
    printf '%s %s\n' "$c" "$u"
  done
done
echo == list ==
curl -sL -m 25 https://ftp.mozilla.org/pub/firefox/releases/ | grep -oE '[0-9]+\.[0-9.]+esr/' | sort -uV | tail -6