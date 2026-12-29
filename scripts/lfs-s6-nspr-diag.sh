#!/bin/bash
cd /root/qianyu-lfs/lfs/build/s6/nspr/nspr-4.41/nspr || exit 1
echo "== config.log =="
grep -E 'USE_64|CPU_ARCH|OS_TARGET|CC=' config.log 2>/dev/null | head -20
echo "== autoconf.mk =="
cat config/autoconf.mk 2>/dev/null | head -30
echo "== configure 64 opt =="
grep -nE '64bit|USE_64|m32|CPU_ARCH' configure | head -20