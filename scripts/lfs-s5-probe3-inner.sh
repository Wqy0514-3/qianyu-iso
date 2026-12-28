#!/bin/bash
# 探查 LFS 系统当前的图形会话条件：logind/PAM/dbus/udev/内核输入/DRM
export PATH=/usr/bin:/usr/sbin LC_ALL=C
LOG=/tmp/s4-inner.log
: > "$LOG"
{
echo "== systemd-logind =="
ls -l /usr/lib/systemd/systemd-logind /lib/systemd/systemd-logind 2>&1 | head -3
ls -l /lib/systemd/system/dbus-org.freedesktop.login1.service 2>&1
ls /etc/systemd/system/multi-user.target.wants 2>&1 | head -30
echo "== pam =="
ls /etc/pam.d 2>&1 | head -20
grep -l pam_systemd /etc/pam.d/* 2>/dev/null | head
ls /usr/lib/security /lib/security 2>&1 | head -20
echo "== dbus =="
ls -l /usr/bin/dbus-daemon /usr/bin/dbus-broker 2>&1 | head -3
ls /usr/share/dbus-1/system-services 2>&1 | head -10
ls /etc/dbus-1/system.d 2>&1 | head -10
echo "== seatd/udev =="
ls -l /usr/bin/seatd /usr/sbin/seatd /usr/lib/systemd/systemd-udevd 2>&1 | head -4
ls /etc/udev/rules.d /usr/lib/udev/rules.d 2>&1 | head -10
echo "== systemd build options =="
systemctl --version | head -3
strings /usr/lib/systemd/systemd 2>/dev/null | grep -m3 -i "pam\|logind" | head -3
echo "== systemd units of interest =="
ls /usr/lib/systemd/system | grep -E "^(dbus|systemd-logind|getty|seatd|greetd|labwc)" | head -20
echo "== kernel input/drm =="
grep -E "^CONFIG_(INPUT_EVDEV|INPUT_UINPUT|KEYBOARD_ATKBD|MOUSE_PS2|SERIO_I8042|HID_GENERIC|DRM_VMWGFX|FRAMEBUFFER_CONSOLE|VT_CONSOLE|FB_VESA|DRM_SIMPLEDRM|SYSFB)=" /boot/config-6.8.12-qianyu
ls /usr/lib/modules/6.8.12-qianyu/kernel/drivers/input/ 2>/dev/null | head
echo "== root home/profile =="
cat /root/.bash_profile 2>/dev/null | head -60
echo "== exist desktop bits =="
ls /usr/bin | grep -E "labwc|foot|sway|waybar|yambar|fuzzel|bemenu|wofi|swaybg|grim|slurp|weston|epiphany|firefox|chromium" | head -20
} >> "$LOG" 2>&1
echo PROBE3-DONE >> "$LOG"