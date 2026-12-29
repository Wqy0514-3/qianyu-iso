#!/bin/bash
set -e
R=/root/qianyu-build/rootfs
O=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay
S=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/opensource/qianyu
QML1="$R/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
QML2="$O/usr/share/kpackage/kcms/kcm_about-distro/contents/ui/main.qml"
sed -i -e 's#github.com/Wqy0514-3/qianyu"#github.com/Wqy0514-3/qianyu-iso"#' -e 's#gitee.com/qywangluokeji/qianyu"#gitee.com/qywangluokeji/qianyu-iso"#' "$QML1" "$QML2"
grep -n 'repoGithub\|repoGitee' "$QML1" | head -4
# README / docs 中的仓库链接和项目名
for f in "$S/README.md" "$S/docs/qianyu-交付说明.md" /mnt/c/Users/Administrator/Desktop/trae/Linuxqy/qianyu-交付说明.md; do
  [ -f "$f" ] || continue
  sed -i -e 's#github.com/Wqy0514-3/qianyu\b#github.com/Wqy0514-3/qianyu-iso#g' -e 's#gitee.com/qywangluokeji/qianyu\b#gitee.com/qywangluokeji/qianyu-iso#g' "$f"
done
sed -i '1s/^# qianyu（乾羽）1.1 LTS$/# qianyu-iso · qianyu（乾羽）1.1 LTS/' "$S/README.md"
head -3 "$S/README.md"
echo "repo-name edits done"