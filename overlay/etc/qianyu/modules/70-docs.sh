# DESCRIPTION: 系统介绍与使用教程（写入系统并可由 Agent 读取）
# 模块：70-docs.sh —— 校验文档与 Agent 入口
set -u
DOCS=/usr/share/qianyu/docs
AGENT=/etc/qianyu/AGENTS.md

case "${1:-status}" in
  apply)
    ls "$DOCS" >/dev/null 2>&1 || { echo "文档目录缺失: $DOCS" >&2; exit 1; }
    ln -sfn "$DOCS/SYSTEM.md" "$DOCS/系统介绍.md" 2>/dev/null || true
    echo "系统文档已就位：$DOCS/SYSTEM.md（系统介绍）、TUTORIAL.md（使用教程）、MODULES.md（模块说明）、AGENT-GUIDE.md（Agent 指南）、manual.html（中文图文手册）"
    echo "Agent 入口：$AGENT" ;;
  status)
    if [ -r "$DOCS/SYSTEM.md" ] && [ -r "$DOCS/TUTORIAL.md" ] && [ -r "$AGENT" ]; then
      echo "已启用：系统介绍、使用教程、Agent 入口文档均可读"
    else
      echo "文档不完整"
    fi ;;
  *) echo "用法: $0 apply|status" ;;
esac