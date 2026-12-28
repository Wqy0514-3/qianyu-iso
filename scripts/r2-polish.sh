R=/root/qianyu-build/rootfs
cat > $R/tmp/qa_polish.py <<'PYEOF'
import pathlib
p = pathlib.Path('/etc/qianyu/modules/50-desktop-theme.sh')
t = p.read_text(encoding='utf-8')
t = t.replace('# DESCRIPTION: 现代简约桌面主题（qianyu 浅色配色 + 居中悬浮圆角任务栏 + 乾羽蓝强调色）', '# DESCRIPTION: 现代可爱简约桌面主题（马卡龙粉紫配色 + 圆角窗口 + 居中悬浮圆角任务栏 + 玫瑰粉强调色）')
t = t.replace('echo "现代简约主题已应用到用户 $TARGET_USER（浅色配色 qianyu + 圆角悬浮居中任务栏 + 乾羽壁纸）。重新登录后完全生效。"', 'echo "现代可爱简约主题已应用到用户 $TARGET_USER（配色 qianyu + 圆角窗口 + 悬浮居中任务栏 + 马卡龙云朵壁纸）。重新登录后完全生效。"')
t = t.replace('echo "已启用：现代简约主题 org.qianyu.win11 + 配色 qianyu（$TARGET_USER）"', 'echo "已启用：现代可爱简约主题 org.qianyu.win11 + 配色 qianyu（$TARGET_USER）"')
p.write_text(t, encoding='utf-8')

p = pathlib.Path('/usr/bin/qianyu')
t = p.read_text(encoding='utf-8')
t = t.replace('echo "桌面环境 : KDE Plasma（Win11 风格）"', 'echo "桌面环境 : KDE Plasma（现代可爱简约 · Win11 风格布局）"')
t = t.replace('echo "预装组件 : Firefox 浏览器 / Wine (exe) / Waydroid (apk) / Fcitx5+Rime 开源输入法 / Linux 命令"', 'echo "预装组件 : Firefox 浏览器 / Wine (exe) / Waydroid (apk，内置离线安卓镜像) / Fcitx5+Rime 开源输入法 / Linux 命令"')
t = t.replace('echo "系统文档 : $QIANYU_DOCS_DIR/SYSTEM.md"', 'echo "系统文档 : $QIANYU_DOCS_DIR/SYSTEM.md"\n  echo "中文手册 : $QIANYU_DOCS_DIR/manual.html"')
p.write_text(t, encoding='utf-8')
print('POLISH_OK')
PYEOF
chroot $R python3 /tmp/qa_polish.py
bash -n $R/usr/bin/qianyu && bash -n $R/etc/qianyu/modules/50-desktop-theme.sh && echo SYNTAX_OK
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
cp -f $R/usr/bin/qianyu $OV/usr/bin/qianyu
cp -f $R/etc/qianyu/modules/50-desktop-theme.sh $OV/etc/qianyu/modules/50-desktop-theme.sh
chroot $R env LANG=zh_CN.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/bin/qianyu info