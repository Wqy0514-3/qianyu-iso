set -e
R=/root/qianyu-build/rootfs
L=$R/usr/share/plasma/look-and-feel/org.qianyu.win11
OV=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/overlay

# --- 1) 壁纸（新可爱马卡龙，已在前面 cp） ---
rm -f $R/usr/share/wallpapers/qianyu/contents/images/qianyu-wallpaper-old.png

# --- 2) 新主题图标（Splash 标志 + 应用图标统一粉色可爱风） ---
cat > $L/contents/splash/images/qianyu.svg <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#FFB6D3"/>
      <stop offset="0.55" stop-color="#F27BAA"/>
      <stop offset="1" stop-color="#B98CEB"/>
    </linearGradient>
    <linearGradient id="shine" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.55"/>
      <stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="fg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#FFFFFF"/>
      <stop offset="1" stop-color="#FFE6F2"/>
    </linearGradient>
  </defs>
  <rect x="12" y="12" width="232" height="232" rx="58" fill="url(#bg)"/>
  <path d="M12 70 C12 38 38 12 70 12 L186 12 C150 40 70 60 12 112 Z" fill="url(#shine)"/>
  <circle cx="116" cy="118" r="52" fill="none" stroke="url(#fg)" stroke-width="20"/>
  <path d="M152 154 L194 196" stroke="url(#fg)" stroke-width="22" stroke-linecap="round"/>
  <path d="M90 102 C112 84 138 86 156 102 C134 104 112 112 96 128 C100 116 92 108 90 102 Z" fill="#FFD9A0"/>
  <path d="M198 56 L203 70 L217 75 L203 80 L198 94 L193 80 L179 75 L193 70 Z" fill="#FFFFFF" opacity="0.95"/>
  <circle cx="64" cy="196" r="7" fill="#FFFFFF" opacity="0.85"/>
  <circle cx="206" cy="150" r="5" fill="#FFFFFF" opacity="0.7"/>
</svg>
EOF
cp -f $L/contents/splash/images/qianyu.svg $R/usr/share/icons/hicolor/scalable/apps/qianyu.svg

# --- 3) 新 Splash.qml ---
cat > $L/contents/splash/Splash.qml <<'EOF'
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
EOF

# --- 4) 主题包元数据 ---
cat > $L/metadata.desktop <<'EOF'
[Desktop Entry]
Name=qianyu 现代可爱简约
Comment=qianyu 定制主题：马卡龙粉紫渐变、云朵泡泡壁纸、圆角悬浮居中任务栏 · 蒙阴乾羽网络科技有限公司
Encoding=UTF-8
Type=Service
X-KDE-ServiceTypes=Plasma/LookAndFeel
X-KDE-PluginInfo-Author=蒙阴乾羽网络科技有限公司
X-KDE-PluginInfo-Email=qy@qycn.cc
X-KDE-PluginInfo-License=GPLv2+
X-KDE-PluginInfo-Name=org.qianyu.win11
X-KDE-PluginInfo-Version=1.1
X-KDE-PluginInfo-Website=https://qy69.cn
EOF
cat > $L/metadata.json <<'EOF'
{
    "KPlugin": {
        "Authors": [{"Email": "qy@qycn.cc", "Name": "蒙阴乾羽网络科技有限公司"}],
        "Category": "",
        "Description": "qianyu 现代可爱简约桌面（马卡龙粉紫渐变、云朵泡泡壁纸、圆角、悬浮居中任务栏、玫瑰粉强调色）",
        "Id": "org.qianyu.win11",
        "License": "GPLv2+",
        "Name": "qianyu 现代可爱简约",
        "ServiceTypes": ["Plasma/LookAndFeel"],
        "Version": "1.1",
        "Website": "https://qy69.cn"
    },
    "Keywords": "Desktop;Workspace;Appearance;Look and Feel;Logout;Lock;Suspend;Shutdown;Hibernate;",
    "X-Plasma-API": "5.0"
}
EOF
sed -i 's/^BorderSize=Small/BorderSize=Normal/' $L/contents/defaults
grep -n 'BorderSize' $L/contents/defaults

# --- 5) kdeglobals / kwinrc（skel + 模板）：圆角更大、现代可爱 ---
for f in $R/etc/skel/.config/kwinrc $R/etc/qianyu/templates/kwinrc.append; do sed -i 's/^BorderSize=Small/BorderSize=Normal/' "$f"; done
grep -n 'BorderSize' $R/etc/skel/.config/kwinrc $R/etc/qianyu/templates/kwinrc.append

# --- 6) 壁纸元数据 ---
cat > $R/usr/share/wallpapers/qianyu/metadata.json <<'EOF'
{
  "KPlugin": {
    "Id": "qianyu",
    "Name": "qianyu 默认壁纸",
    "Description": "qianyu 1.1 LTS 默认壁纸（现代可爱简约 · 马卡龙云朵泡泡）· 蒙阴乾羽网络科技有限公司",
    "Authors": [{"Name": "蒙阴乾羽网络科技有限公司", "Email": "qy@qycn.cc"}],
    "License": "CC-BY-4.0",
    "Website": "https://qy69.cn"
  }
}
EOF
echo THEME_A_OK