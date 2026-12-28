/*
 * qianyu「关于此系统」设置页（System Settings KCM · QML）
 * 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
 * 说明：本文件替换 KDE kinfocenter 自带的 about-distro 页面，展示 qianyu 公司与系统信息。
 */
import QtQuick 2.15
import QtQuick.Controls 2.15 as QQC2
import QtQuick.Layouts 1.15

import org.kde.kirigami 2.20 as Kirigami
import org.kde.kcm 1.6 as KCM
import org.kde.plasma.core 2.0 as PlasmaCore

KCM.SimpleKCM {
    id: root

    KCM.ConfigModule.buttons: KCM.ConfigModule.NoAdditionalButton

    implicitWidth: Kirigami.Units.gridUnit * 32
    implicitHeight: Kirigami.Units.gridUnit * 32

    topPadding: 26
    bottomPadding: 26
    leftPadding: 26
    rightPadding: 26

    property string kernelVersion: "正在读取…"
    property string archName: "x86_64"
    readonly property string systemTitle: "qianyu 1.1 LTS"
    readonly property string systemTagline: "现代 · 可爱 · 简约的中文 Linux 桌面系统"
    readonly property string systemBase: "Ubuntu 24.04 LTS (Noble) · KDE Plasma 5.27"
    readonly property string systemPreinstalled: "Firefox 浏览器 · Wine (exe) · Waydroid (apk) · Fcitx5 + Rime 中文输入法"
    readonly property string companyName: "蒙阴乾羽网络科技有限公司"
    readonly property string companyEmail: "qy@qycn.cc"
    readonly property string companySite: "https://qy69.cn"
    readonly property string repoGithub: "https://github.com/Wqy0514-3/qianyu"
    readonly property string repoGitee: "https://gitee.com/qywangluokeji/qianyu"

    PlasmaCore.DataSource {
        engine: "executable"
        connectedSources: ["uname -r"]
        onNewData: {
            var out = (data && data.stdout) ? String(data.stdout).trim() : ""
            if (out.length > 0) {
                root.kernelVersion = out
            }
        }
    }

    PlasmaCore.DataSource {
        engine: "executable"
        connectedSources: ["uname -m"]
        onNewData: {
            var out = (data && data.stdout) ? String(data.stdout).trim() : ""
            if (out.length > 0) {
                root.archName = out
            }
        }
    }

    function copySystemInfo() {
        var info = root.systemTitle + "\n"
            + "出品：" + root.companyName + "\n"
            + "邮箱：" + root.companyEmail + "\n"
            + "官网：" + root.companySite + "\n"
            + "基础：" + root.systemBase + "\n"
            + "内核：" + root.kernelVersion + " (" + root.archName + ")\n"
            + "开源：GitHub " + root.repoGithub + " · Gitee " + root.repoGitee
        if (typeof kcm !== "undefined" && kcm && kcm.storeInClipboard) {
            kcm.storeInClipboard(info)
        } else if (typeof kcm !== "undefined" && kcm && kcm.copyToClipboard) {
            kcm.copyToClipboard()
        }
    }

    ColumnLayout {
        spacing: 16

        /* ============ 顶部品牌卡片 ============ */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 148
            radius: 22
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#FFD3E4" }
                GradientStop { position: 0.5; color: "#FFEDF5" }
                GradientStop { position: 1.0; color: "#E4D7FF" }
            }
            border.width: 1
            border.color: "#FFE3EF"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 20

                Image {
                    source: "file:///usr/share/icons/hicolor/256x256/apps/qianyu.png"
                    Layout.preferredWidth: 100
                    Layout.preferredHeight: 100
                    Layout.alignment: Qt.AlignVCenter
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 200
                    sourceSize.height: 200
                    smooth: true

                    Rectangle {
                        visible: parent.status !== Image.Ready
                        anchors.fill: parent
                        radius: 26
                        color: "#E86396"
                        QQC2.Label {
                            anchors.centerIn: parent
                            text: "qy"
                            color: "#FFFFFF"
                            font.pointSize: 26
                            font.bold: true
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    QQC2.Label {
                        text: root.systemTitle
                        color: "#B4376F"
                        font.pointSize: 22
                        font.bold: true
                    }
                    QQC2.Label {
                        text: root.systemTagline
                        color: "#6C5580"
                        font.pointSize: 10
                    }
                    RowLayout {
                        spacing: 8
                        Layout.topMargin: 4

                        Rectangle {
                            radius: 12
                            color: "#FFFFFF"
                            implicitHeight: 26
                            implicitWidth: brandChip.implicitWidth + 22
                            QQC2.Label {
                                id: brandChip
                                anchors.centerIn: parent
                                text: root.companyName
                                color: "#C2417A"
                                font.pointSize: 9
                                font.bold: true
                            }
                        }
                        Rectangle {
                            radius: 12
                            color: "#FFFFFF"
                            implicitHeight: 26
                            implicitWidth: mailChip.implicitWidth + 22
                            QQC2.Label {
                                id: mailChip
                                anchors.centerIn: parent
                                text: "官方邮箱 " + root.companyEmail
                                color: "#7D5FA3"
                                font.pointSize: 9
                            }
                        }
                    }
                }
            }
        }

        /* ============ 公司信息卡片 ============ */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: companyCol.implicitHeight + 40
            radius: 18
            color: "#FFFFFF"
            border.width: 1
            border.color: "#F6DCE9"

            ColumnLayout {
                id: companyCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 20
                spacing: 12

                RowLayout {
                    spacing: 8
                    Rectangle { width: 5; height: 16; radius: 2.5; color: "#E86396" }
                    QQC2.Label { text: "公司与版权信息"; color: "#B4376F"; font.pointSize: 12; font.bold: true }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 18
                    rowSpacing: 10

                    QQC2.Label { text: "公司名称"; color: "#A4789C"; font.pointSize: 10; Layout.preferredWidth: 78 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.companyName; color: "#40304C"; font.pointSize: 10; font.bold: true }

                    QQC2.Label { text: "联系邮箱"; color: "#A4789C"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: "<a href='mailto:" + root.companyEmail + "'>" + root.companyEmail + "</a>"; textFormat: Text.RichText; linkColor: "#D64C86"; color: "#40304C"; font.pointSize: 10; onLinkActivated: Qt.openUrlExternally(link); HoverHandler { cursorShape: Qt.PointingHandCursor } }

                    QQC2.Label { text: "官方网站"; color: "#A4789C"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: "<a href='" + root.companySite + "'>" + root.companySite + "</a>"; textFormat: Text.RichText; linkColor: "#D64C86"; color: "#40304C"; font.pointSize: 10; onLinkActivated: Qt.openUrlExternally(link); HoverHandler { cursorShape: Qt.PointingHandCursor } }

                    QQC2.Label { text: "开源仓库"; color: "#A4789C"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: "<a href='" + root.repoGithub + "'>GitHub</a> · <a href='" + root.repoGitee + "'>Gitee</a>"; textFormat: Text.RichText; linkColor: "#D64C86"; color: "#40304C"; font.pointSize: 10; onLinkActivated: Qt.openUrlExternally(link); HoverHandler { cursorShape: Qt.PointingHandCursor } }
                }
            }
        }

        /* ============ 系统信息卡片 ============ */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: systemCol.implicitHeight + 40
            radius: 18
            color: "#FFFFFF"
            border.width: 1
            border.color: "#EADFF7"

            ColumnLayout {
                id: systemCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 20
                spacing: 12

                RowLayout {
                    spacing: 8
                    Rectangle { width: 5; height: 16; radius: 2.5; color: "#9B7BE0" }
                    QQC2.Label { text: "系统信息"; color: "#7B57C4"; font.pointSize: 12; font.bold: true }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 18
                    rowSpacing: 10

                    QQC2.Label { text: "系统版本"; color: "#8E7CA8"; font.pointSize: 10; Layout.preferredWidth: 78 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.systemTitle + "（长期支持版）"; color: "#40304C"; font.pointSize: 10; font.bold: true }

                    QQC2.Label { text: "系统基础"; color: "#8E7CA8"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.systemBase; color: "#40304C"; font.pointSize: 10 }

                    QQC2.Label { text: "内核版本"; color: "#8E7CA8"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.kernelVersion; color: "#40304C"; font.pointSize: 10 }

                    QQC2.Label { text: "系统架构"; color: "#8E7CA8"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.archName; color: "#40304C"; font.pointSize: 10 }

                    QQC2.Label { text: "预装组件"; color: "#8E7CA8"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: root.systemPreinstalled; color: "#40304C"; font.pointSize: 10; wrapMode: Text.Wrap }

                    QQC2.Label { text: "隐私说明"; color: "#8E7CA8"; font.pointSize: 10 }
                    Kirigami.SelectableLabel { Layout.fillWidth: true; text: "不收集、不上传任何用户数据，所有功能均可离线使用"; color: "#40304C"; font.pointSize: 10; wrapMode: Text.Wrap }
                }
            }
        }

        /* ============ 操作按钮 ============ */
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 12

            QQC2.Button {
                id: btnSite
                implicitHeight: 40
                implicitWidth: siteLbl.implicitWidth + 44
                contentItem: QQC2.Label { id: siteLbl; text: "访问官网"; color: "#FFFFFF"; font.pointSize: 10; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: 20; color: btnSite.hovered ? "#F07FAB" : "#E86396"; Behavior on color { ColorAnimation { duration: 120 } } }
                onClicked: Qt.openUrlExternally(root.companySite)
            }
            QQC2.Button {
                id: btnMail
                implicitHeight: 40
                implicitWidth: mailLbl.implicitWidth + 44
                contentItem: QQC2.Label { id: mailLbl; text: "发送邮件"; color: "#C2417A"; font.pointSize: 10; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: 20; color: btnMail.hovered ? "#FFDCEA" : "#FFF2F7"; border.width: 1; border.color: "#F7B6D0" }
                onClicked: Qt.openUrlExternally("mailto:" + root.companyEmail)
            }
            QQC2.Button {
                id: btnManual
                implicitHeight: 40
                implicitWidth: manualLbl.implicitWidth + 44
                contentItem: QQC2.Label { id: manualLbl; text: "打开系统手册"; color: "#7B57C4"; font.pointSize: 10; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: 20; color: btnManual.hovered ? "#EADFFB" : "#F5F0FF"; border.width: 1; border.color: "#D4C2F5" }
                onClicked: Qt.openUrlExternally("file:///usr/share/qianyu/docs/manual.html")
            }
            QQC2.Button {
                id: btnCopy
                implicitHeight: 40
                implicitWidth: copyLbl.implicitWidth + 44
                contentItem: QQC2.Label { id: copyLbl; text: "复制系统信息"; color: "#7B57C4"; font.pointSize: 10; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: 20; color: btnCopy.hovered ? "#EADFFB" : "#F5F0FF"; border.width: 1; border.color: "#D4C2F5" }
                onClicked: root.copySystemInfo()
            }
            Item { Layout.fillWidth: true }
        }

        /* ============ 页脚 ============ */
        QQC2.Label {
            Layout.fillWidth: true
            Layout.topMargin: 2
            horizontalAlignment: Text.AlignHCenter
            text: "© 2026 " + root.companyName + " · " + root.systemTitle + " · 保留所有权利"
            color: "#B39FC4"
            font.pointSize: 9
        }
    }
}