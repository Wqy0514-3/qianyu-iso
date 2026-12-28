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
                Text { text: "qianyu 1.1 LTS"; color: "#D6457F"; font.pixelSize: 36; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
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
                Text { text: "qianyu 桌面特性"; color: "#D6457F"; font.pixelSize: 30; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 保留完整 Linux 命令与 apt 软件源"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 预装 Firefox 浏览器（中文界面）"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· Wine 运行轻量 exe，Waydroid 运行 apk"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· Fcitx5 + Rime 开源中文输入法，可自由切换"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "· 模块化管理：qianyu module list / doctor"; color: "#223"; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
