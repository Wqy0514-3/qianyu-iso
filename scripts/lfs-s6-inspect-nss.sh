#!/bin/bash
D=/root/qianyu-lfs/sources/s6
echo "== nss =="
tar -tf "$D/nss-3.134.tar.gz" | head -25
echo ...
tar -tf "$D/nss-3.134.tar.gz" | grep -E 'meson\.build$|build\.sh$|nss\.gyp$|coreconf' | head -12
echo "== nspr =="
tar -tf "$D/nspr-4.41.tar.gz" | head -6