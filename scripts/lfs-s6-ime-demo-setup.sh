#!/bin/bash
# 临时：写入输入法测试页 + 调试标记（验证后删除并重建干净镜像）
L=/root/qianyu-lfs/lfs
cat > "$L/usr/share/qianyu/ime-test.html" <<'EOF'
<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8"><title>输入法测试</title>
<style>body{font-family:sans-serif;background:#fff7fb;padding:40px}textarea{font-size:26px;width:90%;height:120px;border:2px solid #ff8fb1;border-radius:12px;padding:12px}</style></head>
<body><h2>输入法测试</h2><textarea id="t" autofocus></textarea>
<script>window.onload=function(){document.getElementById('t').focus();}</script></body></html>
EOF
touch "$L/etc/qianyu/demo-browser"
echo "file:///usr/share/qianyu/ime-test.html" > "$L/etc/qianyu/demo-browser-url"
ls "$L/etc/qianyu/demo-"*