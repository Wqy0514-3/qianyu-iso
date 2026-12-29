#!/bin/bash
# 虚拟机联调 test29：多窗口模式（multi_windows=true）+ 不设置沉浸策略，连续 3 次启动/关闭应用验证稳定与秒开
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root
mkdir -p /var/log/qianyu
LOG=/var/log/qianyu/android-test.log
echo "===== android test29 start $(date '+%F %T')" > "$LOG"
cp -f /root/wd-test-calc.apk /root/wd-test.apk 2>/dev/null
echo "----- [1] install + launch via qianyu-apk --cli" >> "$LOG"
timeout 300 /usr/bin/qianyu-apk --cli /root/wd-test.apk >> "$LOG" 2>&1
echo "install rc=$?" >> "$LOG"
sleep 6
echo "--- service check $(date '+%T')" >> "$LOG"
timeout 8 waydroid shell -u 2000 -- service check SurfaceFlinger >> "$LOG" 2>&1
echo "--- ps initial $(date '+%T')" >> "$LOG"
timeout 15 waydroid shell -- ps -A 2>&1 | grep -E "surfaceflinger|composer|opencalculator" >> "$LOG"
echo "--- prop multiwin: $(timeout 8 waydroid shell -- getprop persist.waydroid.multi_windows 2>&1)" >> "$LOG"
echo "--- topResumed" >> "$LOG"
timeout 15 waydroid shell -u 2000 -- dumpsys activity activities 2>&1 | grep -iE "ResumedActivity|topResumed" | head -3 >> "$LOG"
echo "===== keep 18s (first window) $(date '+%T')" >> "$LOG"
sleep 18
echo "----- [2] force-stop app then relaunch #2 $(date '+%T')" >> "$LOG"
timeout 15 waydroid shell -u 2000 -- am force-stop com.darkempire78.opencalculator >> "$LOG" 2>&1
sleep 3
t0=$(date +%s)
timeout 90 /usr/bin/qianyu-apk --launch com_darkempire78_opencalculator >> "$LOG" 2>&1
rc=$?; t1=$(date +%s)
echo "relaunch2 rc=$rc elapsed=$((t1-t0))s" >> "$LOG"
sleep 4
echo "--- ps after relaunch2 $(date '+%T')" >> "$LOG"
timeout 15 waydroid shell -- ps -A 2>&1 | grep -E "surfaceflinger|composer|opencalculator" >> "$LOG"
echo "===== keep 14s (second window) $(date '+%T')" >> "$LOG"
sleep 14
echo "----- [3] relaunch #3 directly $(date '+%T')" >> "$LOG"
t0=$(date +%s)
timeout 90 /usr/bin/qianyu-apk --launch com_darkempire78_opencalculator >> "$LOG" 2>&1
rc=$?; t1=$(date +%s)
echo "relaunch3 rc=$rc elapsed=$((t1-t0))s" >> "$LOG"
sleep 4
echo "--- ps after relaunch3 $(date '+%T')" >> "$LOG"
timeout 15 waydroid shell -- ps -A 2>&1 | grep -E "surfaceflinger|composer|opencalculator" >> "$LOG"
echo "--- service check $(date '+%T')" >> "$LOG"
timeout 8 waydroid shell -u 2000 -- service check SurfaceFlinger >> "$LOG" 2>&1
echo "===== keep 16s (third window) $(date '+%T')" >> "$LOG"
sleep 16
echo "----- save logcat $(date '+%T')" >> "$LOG"
timeout 25 waydroid shell -- logcat -d > /root/logcat-full.txt 2>&1
timeout 20 waydroid shell -- logcat -b crash -d > /root/logcat-crash.txt 2>&1
echo "----- [4] uninstall slug $(date '+%T')" >> "$LOG"
timeout 120 /usr/bin/qianyu-apk --uninstall com_darkempire78_opencalculator >> "$LOG" 2>&1
echo "uninstall rc=$?" >> "$LOG"
for i in 1 2 3 4 5; do
  out=$(timeout 10 waydroid shell -u 2000 -- pm list packages com.darkempire78.opencalculator 2>&1)
  echo "pm list try$i: $out" >> "$LOG"
  case "$out" in *"Can't find service"*) sleep 2 ;; *) break ;; esac
done
echo "--- desktop conf after" >> "$LOG"
ls -la /root/.local/share/qianyu/desktop >> "$LOG" 2>&1
echo "--- apps after" >> "$LOG"
ls -la /root/.local/share/qianyu/apps >> "$LOG" 2>&1
echo "===== android test29 done $(date '+%F %T')" >> "$LOG"