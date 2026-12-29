#!/bin/bash
B=https://mirrors.tuna.tsinghua.edu.cn/debian
curl -sL -m 25 "$B/pool/main/g/gyp/" | grep -oE 'href="gyp_[^"]+\.deb"' | sed 's/href="//;s/"//' | sort -uV | tail -5