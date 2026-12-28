# DESCRIPTION: 品牌与发行版标识（qianyu / 蒙阴乾羽网络科技有限公司）
# 模块：00-branding.sh  —— 管理发行版名称、公司信息、issue/motd 等品牌展示
set -u
case "${1:-status}" in
  apply)
    if [ -w /etc ]; then
      sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="qianyu 1.1 LTS"/' /usr/lib/os-release 2>/dev/null || true
    fi
    echo "branding 已应用：qianyu 1.1 LTS · 蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn"
    ;;
  status)
    if grep -q '^NAME="qianyu"' /usr/lib/os-release 2>/dev/null; then
      echo "已启用：qianyu 品牌标识生效"
    else
      echo "未启用"
    fi ;;
  *) echo "用法: $0 apply|status" ;;
esac