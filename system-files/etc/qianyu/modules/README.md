# qianyu 功能模块目录

每个子目录是一个独立功能模块，结构：

```
/etc/qianyu/modules/<模块名>/
  meta          模块说明：NAME= / DESC= / VERSION=
  enable.sh     （可选）启用脚本，执行后生成 enable 标记
  disable.sh    （可选）停用脚本
  enable        存在即表示该模块已启用
```

管理命令：

```bash
qianyu module list               # 列出全部模块与启用状态
qianyu module status <模块名>    # 查看某模块详情
qianyu module enable <模块名>    # 启用模块（执行 enable.sh）
qianyu module disable <模块名>   # 停用模块（执行 disable.sh 并移除 enable）
```

规划模块：desktop（桌面环境）、browser（Firefox 浏览器）、input（中文输入法）、
android（Waydroid 安卓环境）、wine（Windows 应用兼容）、deb（DEB 包安装）、
env（环境变量）、theme（现代主题）、docs（系统文档）、updates（系统更新）。