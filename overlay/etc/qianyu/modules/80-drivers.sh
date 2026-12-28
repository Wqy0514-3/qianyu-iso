# DESCRIPTION: 硬件驱动与固件（WiFi / 蓝牙 / USB / 触控板 / 显卡 / 声卡 / 摄像头 / 指纹等）
# 模块：80-drivers.sh —— 内核模块 + linux-firmware 全量固件 + 微码 + 常用用户态驱动栈
set -u

drv_report() {
  echo "== 驱动与固件总览 =="
  if [ -d /lib/firmware ] && [ "$(ls /lib/firmware 2>/dev/null | wc -l)" -gt 20 ]; then
    echo "固件目录：/lib/firmware 已内置（$(ls /lib/firmware | wc -l) 个厂商目录/文件）"
  else
    echo "固件目录：未找到 /lib/firmware"
  fi
  for p in linux-firmware firmware-sof-signed intel-microcode amd64-microcode bluez network-manager wireless-regdb libinput-tools xserver-xorg-input-libinput xserver-xorg-input-wacom dkms linux-headers-generic usbutils pciutils; do
    if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "install ok installed"; then
      echo "  [已装] $p"
    else
      echo "  [未装] $p"
    fi
  done
  echo
  echo "== 无线网卡 =="
  if command -v nmcli >/dev/null 2>&1; then
    nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | grep -E "^[^:]+:wifi" || echo "未检测到 WiFi 网卡（虚拟机中通常无无线网卡）"
  fi
  echo
  echo "== 蓝牙 =="
  if command -v bluetoothctl >/dev/null 2>&1; then
    (bluetoothctl show 2>/dev/null | head -6) || true
  else
    echo "bluez 未安装"
  fi
  echo
  echo "== 输入设备（触控板/鼠标/键盘/触摸屏/数位板）=="
  if command -v libinput >/dev/null 2>&1; then
    libinput list-devices 2>/dev/null | grep -E "^Device:|Capabilities:" | head -40 || true
  fi
  echo
  echo "== USB 设备 =="
  command -v lsusb >/dev/null 2>&1 && lsusb 2>/dev/null | head -20
}

case "${1:-status}" in
  status)
    drv_report
    ;;
  apply)
    echo "驱动模块就绪：内核模块、固件、微码与输入/无线/蓝牙/USB 驱动栈均由发行版内核与预装包提供。"
    echo "可用 'qianyu module 80-drivers status' 查看本机驱动状态。"
    ;;
  *)
    echo "用法: $0 status|apply"
    ;;
esac