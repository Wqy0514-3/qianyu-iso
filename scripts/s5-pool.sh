#!/bin/bash
# usage: s5-pool.sh <dir>  -> print file links in a debian pool dir
curl -sL --connect-timeout 15 -m 60 "https://deb.debian.org/debian/pool/main/$1/" | grep -oE 'href="[^"]+"' | sed 's/href="//;s/"$//' | grep -v '^?' | head -80