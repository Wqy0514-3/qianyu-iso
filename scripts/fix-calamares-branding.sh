#!/bin/bash
# 修复 Calamares 品牌配置：补回 slideshow 键，替换为 qianyu 自己的幻灯片
set -e
BD=/root/qianyu-build/rootfs/etc/calamares/branding/kubuntu
cat > "$BD/show.qml" <<'EOF'
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Slide {
        Item {
            width: parent.width; height: parent.height
            Column {
                anchors.centerIn: parent
                spacing: 14
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: "qianyu-logo.svg"
                    height: 150; width: 150
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                Text { text: "qianyu 1.0 LTS"; color: "#0b3a66"; font.pixelSize: 36; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "基于 Linux 内核的桌面操作系统"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "蒙阴乾羽网络科技有限公司"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "qy@qycn.cc  ·  https://qy69.cn"; color: "#0068C8"; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
    Slide {
        Item {
            width: parent.width; height: parent.height
            Column {
                anchors.centerIn: parent
                spacing: 14
                Text { text: "qianyu 桌面特性"; color: "#0b3a66"; font.pixelSize: 30; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 保留完整 Linux 命令与 apt 软件源"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 预装 Firefox 浏览器（中文界面）"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· Wine 运行轻量 exe，Waydroid 运行 apk"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· Fcitx5 + Rime 开源中文输入法，可自由切换"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 模块化管理：qianyu module list / doctor"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
EOF
chmod 644 "$BD/show.qml"
rm -f "$BD"/[0-9][0-9]_*.png
if ! grep -q '^slideshow:' "$BD/branding.desc"; then
  perl -0pi -e 's/^style:/slideshow: "show.qml"\n\nstyle:/m' "$BD/branding.desc"
fi
grep -n "slideshow\|componentName" "$BD/branding.desc"
ls "$BD" | head -20
echo SHOWQML_OK