#!/bin/bash
M=/root/qianyu-lfs/sources/s5/mesa-24.2.4.tar.xz
echo "== top dir"; tar -tf "$M" | head -3
echo "== meson options (names)"
tar -xf "$M" -O --wildcards "*/meson_options.txt" 2>/dev/null | grep -E "^\s*option\(" | sed -E "s/.*option\(\s*'([^']+)'.*/\1/" | tr '\n' ' '; echo
echo "== meson.options"
tar -xf "$M" -O --wildcards "*/meson.options" 2>/dev/null | grep -E "^\s*option\(" | sed -E "s/.*option\(\s*'([^']+)'.*/\1/" | tr '\n' ' '; echo
echo "== mako probe"
curl -sIL --connect-timeout 15 -m 30 -o /dev/null -w 'pypi=%{http_code}\n' https://pypi.org/simple/mako/
curl -sIL --connect-timeout 15 -m 30 -o /dev/null -w 'pythonhosted=%{http_code}\n' https://files.pythonhosted.org/