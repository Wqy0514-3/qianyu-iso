#!/bin/bash
echo "=== ldd libxul ==="
ldd /usr/lib/firefox-esr/libxul.so 2>&1 | grep -E "not found|=> /" | grep "not found"
echo "=== ldd firefox-esr ==="
ldd /usr/lib/firefox-esr/firefox-esr 2>&1 | grep "not found"
echo "=== ldd libgkrust/libmozgtk/etc ==="
for f in /usr/lib/firefox-esr/*.so; do m=$(ldd "$f" 2>&1 | grep "not found"); [ -n "$m" ] && echo "--$f" && echo "$m"; done
echo "=== total not found (unique) ==="
{ ldd /usr/lib/firefox-esr/libxul.so; ldd /usr/lib/firefox-esr/firefox-esr; ldd /usr/lib/firefox-esr/*.so; ldd /usr/lib/firefox-esr/gmp-clearkey/0.1/*.so; } 2>/dev/null | awk '/not found/{print $1}' | sort -u
echo "=== versions ==="
ls /usr/lib/libnss3.so* /usr/lib/libnspr4.so* /usr/lib/libvpx.so* /usr/lib/libevent-2.1.so* 2>&1 | head -12
echo "FFCHECK-DONE"