/*
 * qianyu「关于此系统」设置页（System Settings KCM · QML）
 * 出品：蒙阴乾羽网络科技有限公司 · qy@qycn.cc · https://qy69.cn
 * 说明：仅使用 QtQuick / QtQuick.Controls / Layouts / KCM 基础组件，全中文展示公司与系统信息。
 */
import QtQuick 2.15
import QtQuick.Controls 2.15 as QQC2
import QtQuick.Layouts 1.15
import org.kde.kcm 1.6 as KCM

KCM.SimpleKCM {
    id: root

    KCM.ConfigModule.buttons: KCM.ConfigModule.NoAdditionalButton

    implicitWidth: 880
    implicitHeight: 720

    topPadding: 26
    bottomPadding: 26
    leftPadding: 26
    rightPadding: 26

    readonly property string companyName: "蒙阴乾羽网络科技有限公司"
    readonly property string companyEmail: "qy@qycn.cc"
    readonly property string companySite: "https://qy69.cn"
    readonly property string repoGithub: "https://github.com/Wqy0514-3/qianyu-iso"
    readonly property string repoGitee: "https://gitee.com/qywangluokeji/qianyu-iso"

    function copySystemInfo() {
        var text = "qianyu 1.1 LTS\n"
            + "出品：" + root.companyName + "\n"
            + "邮箱：" + root.companyEmail + "\n"
            + "官网：" + root.companySite + "\n"
            + "基础：Ubuntu 24.04 LTS (Noble) · KDE Plasma 5.27\n"
            + "开源：" + root.repoGithub + " · " + root.repoGitee
        if (typeof kcm !== "undefined" && kcm && kcm.storeInClipboard) {
            kcm.storeInClipboard(text)
        }
    }

    ColumnLayout {
        spacing: 16

        /* 顶部品牌区 */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 140
            radius: 22
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#FFD3E4" }
                GradientStop { position: 0.5; color: "#FFEDF5" }
                GradientStop { position: 1.0; color: "#E4D7FF" }
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 18

                Image {
                    source: "file:///usr/share/icons/hicolor/256x256/apps/qianyu.png"
                    Layout.preferredWidth: 92
                    Layout.preferredHeight: 92
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 256
                    sourceSize.height: 256
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    QQC2.Label {
                        text: "qianyu 1.1 LTS"
                        color: "#B4376F"
                        font.pointSize: 22
                        font.bold: true
                    }
                    QQC2.Label {
                        text: "现代 · 可爱 · 简约的中文 Linux 桌面系统"
                        color: "#6C5580"
                        font.pointSize: 10
                    }
                    QQC2.Label {
                        text: "出品单位：蒙阴乾羽网络科技有限公司　·　官方邮箱：qy@qycn.cc　·　官网：qy69.cn"
                        color: "#7D5FA3"
                        font.pointSize: 10
                    }
                }
            }
        }

        /* 公司与版权信息 */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: companyCol.implicitHeight + 36
            radius: 18
            color: "#FFFFFF"
            border.width: 1
            border.color: "#F6DCE9"

            ColumnLayout {
                id: companyCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 10

                QQC2.Label { text: "公司与版权信息"; color: "#B4376F"; font.pointSize: 12; font.bold: true }

                QQC2.Label { text: "公司名称：蒙阴乾羽网络科技有限公司"; color: "#40304C"; font.pointSize: 10 }
                QQC2.Label { text: "联系邮箱：qy@qycn.cc"; color: "#40304C"; font.pointSize: 10 }
                QQC2.Label { text: "官方网站：https://qy69.cn"; color: "#40304C"; font.pointSize: 10 }

                RowLayout {
                    spacing: 10
                    QQC2.Button {
                        text: "访问官网"
                        onClicked: Qt.openUrlExternally(root.companySite)
                    }
                    QQC2.Button {
                        text: "发送邮件"
                        onClicked: Qt.openUrlExternally("mailto:" + root.companyEmail)
                    }
                    QQC2.Button {
                        text: "打开系统手册"
                        onClicked: Qt.openUrlExternally("file:///usr/share/qianyu/docs/manual.html")
                    }
                }
            }
        }

        /* 系统信息 */
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: systemCol.implicitHeight + 36
            radius: 18
            color: "#FFFFFF"
            border.width: 1
            border.color: "#EADFF7"

            ColumnLayout {
                id: systemCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 10

                QQC2.Label { text: "系统信息"; color: "#7B57C4"; font.pointSize: 12; font.bold: true }

                QQC2.Label { text: "系统版本：qianyu 1.1 LTS（长期支持版）"; color: "#40304C"; font.pointSize: 10 }
                QQC2.Label { text: "系统基础：Ubuntu 24.04 LTS（Noble）· KDE Plasma 5.27"; color: "#40304C"; font.pointSize: 10 }
                QQC2.Label { text: "系统架构：x86_64（64 位）"; color: "#40304C"; font.pointSize: 10 }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "预装组件：火狐浏览器 · Wine（运行 exe）· Waydroid（运行 apk，安卓环境已内置）· Fcitx5 + Rime 中文输入法 · 完整 Linux 命令"
                    color: "#40304C"
                    font.pointSize: 10
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "隐私说明：本系统不收集、不上传任何用户数据，所有功能均可离线使用。"
                    color: "#40304C"
                    font.pointSize: 10
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "开源地址：GitHub " + root.repoGithub + "　·　Gitee " + root.repoGitee
                    color: "#7D5FA3"
                    font.pointSize: 10
                }

                RowLayout {
                    spacing: 10
                    QQC2.Button {
                        text: "打开开源仓库（GitHub）"
                        onClicked: Qt.openUrlExternally(root.repoGithub)
                    }
                    QQC2.Button {
                        text: "打开开源仓库（Gitee）"
                        onClicked: Qt.openUrlExternally(root.repoGitee)
                    }
                    QQC2.Button {
                        text: "复制系统信息"
                        onClicked: root.copySystemInfo()
                    }
                }
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "© 2026 蒙阴乾羽网络科技有限公司 · qianyu 1.1 LTS · 保留所有权利"
            color: "#B39FC4"
            font.pointSize: 9
        }
    }
}