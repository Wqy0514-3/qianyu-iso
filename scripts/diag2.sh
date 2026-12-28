R=/root/qianyu-build/rootfs
L=$R/usr/share/locale/zh_CN/LC_MESSAGES
echo "== framework mo =="
ls $L | grep -E '^(kxmlgui|kconfigwidgets|kwidgetsaddons|kio5?|kio|knewstuff|ktextwidgets|kiconthemes|ki18n|kcoreaddons|kcompletion|kcmutils|plasma|systemsettings|kinfocenter|dolphin|konsole|kwin|ksmserver|kglobalaccel|kscreen|solid|kde)' | head -60
echo "== count of mo with 5 =="
ls $L | grep -c '5\.mo'
echo "== test konsole mo strings =="
strings $L/konsole.mo 2>/dev/null | grep -a -c '文件' ; strings $L/konsole.mo 2>/dev/null | grep -a -E '^&?File|^&?Edit|^&?Bookmarks' | head
echo "== plasma desktop context menu domain =="
strings $L/plasma_applet_desktop.mo 2>/dev/null | head -5
ls $L | grep -i plasma | head -30
echo "== which packages own mo? sample =="
dpkg -S $L/konsole.mo 2>/dev/null || chroot $R dpkg -S /usr/share/locale/zh_CN/LC_MESSAGES/konsole.mo
chroot $R dpkg -S /usr/share/locale/zh_CN/LC_MESSAGES/dolphin.mo
chroot $R dpkg -S /usr/share/locale/zh_CN/LC_MESSAGES/plasma-workspace.mo 2>/dev/null
echo "== all mo dirs under /usr/share/locale? maybe translations in /usr/share/locale-langpack =="
ls $R/usr/share/locale-langpack 2>/dev/null | head
ls $R/usr/share/locale-langpack/zh_CN/LC_MESSAGES 2>/dev/null | wc -l
echo "== check kxmlgui5.mo in langpack =="
find $R/usr/share -maxdepth 5 -name 'kxmlgui*.mo' 2>/dev/null | head
find $R/usr/share -maxdepth 5 -name 'kconfigwidgets*.mo' 2>/dev/null | head
find $R/usr/share -maxdepth 5 -name 'kwidgetsaddons*.mo' 2>/dev/null | head
find $R/usr/share -maxdepth 5 -name 'kio5*.mo' 2>/dev/null | head
find $R/usr/share -maxdepth 5 -name 'systemsettings*.mo' 2>/dev/null | head
find $R/usr/share -maxdepth 5 -name 'kcm_*.mo' 2>/dev/null | wc -l