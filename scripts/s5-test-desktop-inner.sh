#!/bin/bash
exec > /tmp/s4-inner.log 2>&1
export XDG_RUNTIME_DIR=/run/user/0
mkdir -p "$XDG_RUNTIME_DIR" /var/log/qianyu
chmod 700 "$XDG_RUNTIME_DIR"
export XDG_CONFIG_DIRS=/etc/xdg
export LANG=zh_CN.UTF-8 LC_ALL=zh_CN.UTF-8
echo "== labwc help =="
labwc --help 2>&1 | head -12
echo "== start labwc headless =="
WLR_BACKENDS=headless WLR_RENDERER=gles2 WLR_LIBINPUT_NO_DEVICES=1 WLR_HEADLESS_OUTPUTS=1 EGL_PLATFORM=surfaceless labwc > /tmp/labwc.log 2>&1 &
LB=$!
sleep 2
ls -la /run/user/0
echo "== start qianyu-desktop =="
rm -f /var/log/qianyu/app.log
WAYLAND_DISPLAY=wayland-0 /usr/bin/qianyu-desktop > /tmp/qd.out 2>&1 &
QD=$!
sleep 4
echo "== app.log =="; cat /var/log/qianyu/app.log 2>/dev/null
echo "== qd.out =="; cat /tmp/qd.out 2>/dev/null
echo "== labwc.log tail =="; tail -15 /tmp/labwc.log
kill $QD $LB 2>/dev/null
sleep 1
exit 0