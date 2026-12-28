// qianyu 现代简约桌面布局：底部悬浮圆角任务栏、居中图标、24 小时极简时钟
var panel = new Panel
panel.location = "bottom"
panel.height = 48
try { panel.floating = true } catch (e) {}

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.image';
}

var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["Shortcuts"]
kickoff.writeConfig("global", "Alt+F1")
kickoff.currentConfigGroup = ["Configuration/General"]
kickoff.writeConfig("icon", "qianyu")

panel.addWidget("org.kde.plasma.panelspacer")

var icontasks = panel.addWidget("org.kde.plasma.icontasks")
icontasks.currentConfigGroup = ["Configuration", "General"]
icontasks.writeConfig("launchers", [
    "applications:firefox.desktop",
    "applications:org.kde.dolphin.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:systemsettings.desktop",
    "applications:qianyu-manual.desktop"
])
icontasks.writeConfig("showOnlyMinimized", false)
icontasks.writeConfig("indicateAudioStreams", true)

panel.addWidget("org.kde.plasma.panelspacer")

panel.addWidget("org.kde.plasma.systemtray")

var clock = panel.addWidget("org.kde.plasma.digitalclock")
clock.currentConfigGroup = ["Configuration", "Appearance"]
clock.writeConfig("use24hFormat", 2)
clock.writeConfig("timeFormat", "HH:mm")
clock.writeConfig("showDate", false)
clock.writeConfig("showSeconds", false)