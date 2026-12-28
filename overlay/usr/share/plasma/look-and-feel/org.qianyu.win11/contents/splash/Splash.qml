/*
 * qianyu 1.1 LTS 开机启动画面（Splash）—— 现代可爱简约：马卡龙粉紫渐变 + 泡泡 + 乾羽标志
 * 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

Rectangle {
    id: root

    gradient: Gradient {
        GradientStop { position: 0.0; color: "#FFF9FC" }
        GradientStop { position: 0.55; color: "#FFEAF4" }
        GradientStop { position: 1.0; color: "#EBE4FF" }
    }

    property int stage

    onStageChanged: {
        if (stage == 2) {
            introAnimation.running = true;
        } else if (stage == 5) {
            introAnimation.target = busyIndicator;
            introAnimation.from = 1;
            introAnimation.to = 0;
            introAnimation.running = true;
        }
    }

    // 柔和装饰泡泡
    Rectangle { width: 260; height: 260; radius: 130; color: "#FFFFFF"; opacity: 0.35; x: -80; y: -70 }
    Rectangle { width: 170; height: 170; radius: 85; color: "#FFD1E6"; opacity: 0.35; x: root.width - 110; y: root.height - 160 }
    Rectangle { width: 80; height: 80; radius: 40; color: "#FFFFFF"; opacity: 0.55; x: root.width * 0.18; y: root.height * 0.72 }
    Rectangle { width: 46; height: 46; radius: 23; color: "#C9B8FF"; opacity: 0.45; x: root.width * 0.78; y: root.height * 0.2 }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Column {
            anchors.centerIn: parent
            spacing: PlasmaCore.Units.largeSpacing

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                asynchronous: true
                source: "images/qianyu.svg"
                sourceSize.width: PlasmaCore.Units.gridUnit * 7
                sourceSize.height: PlasmaCore.Units.gridUnit * 7
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "qianyu 1.1 LTS"
                color: "#D6457F"
                font.pixelSize: 28
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "正在启动，请稍候…"
                color: "#8E7AA6"
                font.pixelSize: 13
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "蒙阴乾羽网络科技有限公司  ·  qy69.cn"
                color: "#B496C4"
                font.pixelSize: 11
            }
        }

        Image {
            id: busyIndicator
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: PlasmaCore.Units.gridUnit * 3
            asynchronous: true
            source: "images/busywidget.svgz"
            sourceSize.height: PlasmaCore.Units.gridUnit * 2
            sourceSize.width: PlasmaCore.Units.gridUnit * 2
            RotationAnimator on rotation {
                id: rotationAnimator
                from: 0
                to: 360
                duration: 2000
                loops: Animation.Infinite
                running: PlasmaCore.Units.longDuration > 1
            }
        }
    }

    OpacityAnimator {
        id: introAnimation
        running: false
        target: content
        from: 0
        to: 1
        duration: PlasmaCore.Units.veryLongDuration * 2
        easing.type: Easing.InOutQuad
    }
}
