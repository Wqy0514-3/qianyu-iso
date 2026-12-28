#!/bin/bash
cd /root/qianyu-lfs/sources || exit 1
echo "== wget-list head:"; head -5 wget-list
echo "== existing tarballs:"
ls -1 *.tar.* 2>/dev/null | sort | tr '\n' ' '; echo
echo "== count: $(ls -1 *.tar.* 2>/dev/null | wc -l)"
echo "== missing (by basename):"
awk '{n=$0; sub(/.*\//,"",n); print n}' wget-list | sort > /tmp/wlist.txt
ls -1 *.tar.* 2>/dev/null | sort > /tmp/have.txt
comm -23 /tmp/wlist.txt /tmp/have.txt | tee /tmp/todo3.txt | wc -l
echo "== todo:"; cat /tmp/todo3.txt