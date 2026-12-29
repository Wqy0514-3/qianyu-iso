#!/bin/bash
# 探测可用镜像源，为缺失的 freedesktop 系源码找替代下载地址
probe() { # 名称 url
  local code
  code=$(curl -sIL --connect-timeout 12 -m 25 -o /dev/null -w '%{http_code}' "$2")
  printf '%-4s %-28s %s\n' "$code" "$1" "$2"
}
echo "== 主机连通性 =="
for h in https://mirrors.kernel.org/ https://mirrors.edge.kernel.org/ https://deb.debian.org/ https://archive.ubuntu.com/ https://mirrors.tuna.tsinghua.edu.cn/ https://mirrors.ustc.edu.cn/ https://mirrors.aliyun.com/ https://github.com/ https://codeload.github.com/; do
  probe host "$h"
done
echo "== 候选文件 =="
probe fontconfig-ubuntu https://mirrors.kernel.org/ubuntu/pool/main/f/fontconfig/fontconfig_2.15.0.orig.tar.xz
probe fontconfig-deb https://mirrors.kernel.org/debian/pool/main/f/fontconfig/fontconfig_2.15.0.orig.tar.xz
probe fontconfig-gh https://github.com/freedesktop/fontconfig/archive/refs/tags/2.15.0.tar.gz
probe libdrm-ubuntu https://mirrors.kernel.org/ubuntu/pool/main/libd/libdrm/libdrm_2.4.123.orig.tar.xz
probe libdrm-deb https://mirrors.kernel.org/debian/pool/main/libd/libdrm/libdrm_2.4.123.orig.tar.xz
probe libdrm-ubuntu122 https://mirrors.kernel.org/ubuntu/pool/main/libd/libdrm/libdrm_2.4.122.orig.tar.xz
probe libxkbcommon-gh https://github.com/xkbcommon/libxkbcommon/archive/refs/tags/1.7.0.tar.gz
probe libxkbcommon-gh2 https://github.com/xkbcommon/libxkbcommon/archive/refs/tags/xkbcommon-1.7.0.tar.gz
probe wayland-gh https://github.com/wayland-project/wayland/archive/refs/tags/1.23.1.tar.gz
probe wayland-protocols-gh https://github.com/wayland-project/wayland-protocols/archive/refs/tags/1.36.tar.gz
probe libevdev-gh https://github.com/whot/libevdev/archive/refs/tags/libevdev-1.13.2.tar.gz
probe libevdev-gh2 https://github.com/whot/libevdev/archive/refs/tags/1.13.2.tar.gz
probe libinput-ubuntu https://mirrors.kernel.org/ubuntu/pool/main/libi/libinput/libinput_1.26.2.orig.tar.gz
probe libinput-ubuntu2 https://mirrors.kernel.org/ubuntu/pool/main/libi/libinput/libinput_1.25.0.orig.tar.gz
probe libdisplay-info-gh https://github.com/emersion/libdisplay-info/archive/refs/tags/0.2.0.tar.gz
probe seatd-gh https://github.com/kennylevinsen/seatd/archive/refs/tags/0.8.0.tar.gz
probe wlroots-gh https://github.com/swaywm/wlroots/archive/refs/tags/0.18.1.tar.gz
probe wlroots-ubuntu https://mirrors.kernel.org/ubuntu/pool/universe/w/wlroots/wlroots_0.18.1.orig.tar.gz
probe mesa-gh https://github.com/mesa3d/mesa/archive/refs/tags/mesa-24.2.4.tar.gz
probe mesa-ubuntu https://mirrors.kernel.org/ubuntu/pool/main/m/mesa/mesa_24.2.4.orig.tar.xz
probe mesa-ubuntu3 https://mirrors.kernel.org/ubuntu/pool/main/m/mesa/mesa_24.2.3.orig.tar.xz
probe mesa-deb https://mirrors.kernel.org/debian/pool/main/m/mesa/mesa_24.2.2.orig.tar.xz
probe noto-reg https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Regular.otf
probe noto-med https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Medium.otf
probe noto-emoji https://github.com/googlefonts/noto-emoji/raw/main/fonts/NotoColorEmoji.ttf
probe noto-reg-jsd https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Regular.otf