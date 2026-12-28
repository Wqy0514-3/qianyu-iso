# DESCRIPTION: 打印机与扫描仪（CUPS 打印服务、全套开源打印驱动、KDE 打印管理、惠普 HPLIP、扫描 SANE）
# 模块：85-printing.sh —— 本地/网络 USB 打印机、扫描仪开箱即用
set -u

case "${1:-status}" in
  status)
    echo "== 打印与扫描 =="
    if command -v lpstat >/dev/null 2>&1; then
      echo "CUPS 版本：$(lpstat -v 2>/dev/null | head -1 || true) $(dpkg-query -W -f='${Version}' cups 2>/dev/null)"
      if systemctl is-active --quiet cups 2>/dev/null; then echo "cups 服务：运行中"; else echo "cups 服务：未运行（sudo systemctl enable --now cups）"; fi
    else
      echo "CUPS 未安装：sudo apt install cups printer-driver-all"
    fi
    for p in cups cups-filters printer-driver-all printer-driver-gutenprint printer-driver-postscript-hp hplip print-manager system-config-printer sane-utils sane-airscan; do
      if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "install ok installed"; then echo "  [已装] $p"; else echo "  [未装] $p"; fi
    done
    echo "已配置打印机："
    lpstat -p 2>/dev/null || echo "  暂无（打开“系统设置 → 打印机”或“KDE 打印管理”添加）"
    ;;
  apply)
    echo "打印模块就绪：使用“系统设置 → 打印机”或命令行 lpadmin 添加打印机。"
    ;;
  *)
    echo "用法: $0 status|apply"
    ;;
esac