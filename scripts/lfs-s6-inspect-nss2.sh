#!/bin/bash
D=/root/qianyu-lfs/sources/s6
tar -xOf "$D/nss-3.134.tar.gz" nss-3.134/nss/build.sh | grep -nE 'NSS_USE_SYSTEM|USE_SYSTEM|nspr|gyp|--opt|--target|BUILD_OPT|sqlite' | head -40
echo "== gyp files =="
tar -tf "$D/nss-3.134.tar.gz" | grep -iE 'gyp($|/)' | head -10
echo "== nspr configure =="
tar -tf "$D/nspr-4.41.tar.gz" | grep -E 'nspr-4.41/nspr/configure$|nspr-4.41/nspr/config/' | head -5