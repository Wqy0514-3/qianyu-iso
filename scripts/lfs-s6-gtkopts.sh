#!/bin/bash
D=/root/qianyu-lfs/sources/s6
tar -xOf "$D/gtk-3.24.49.tar.xz" gtk-3.24.49/meson_options.txt | grep -E "^option|choices" | head -60