param([string]$Tag = "log")
# 关闭虚拟机 -> 卸下磁盘 -> 克隆为 raw -> 重新挂上 -> 用 e2fsck 回放日志后读取 qianyu 日志
$root = "C:\Users\Administrator\Desktop\trae\Linuxqy"
$vb = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$vdi = "$root\vm\qianyu\qianyu-disk.vdi"
$raw = "$root\lfs-cache\diag-$Tag.raw"
& $vb controlvm qianyu poweroff 2>$null | Out-Null
for ($i = 0; $i -lt 20; $i++) {
  $s = (& $vb showvminfo qianyu --machinereadable | Select-String '^VMState=')
  if ($s -match 'poweroff') { break }
  Start-Sleep 2
}
& $vb storageattach qianyu --storagectl SATA --port 0 --device 0 --medium none 2>$null | Out-Null
Remove-Item $raw -Force -ErrorAction SilentlyContinue
& $vb clonemedium disk $vdi $raw --format RAW 2>&1 | Select-Object -Last 1
& $vb storageattach qianyu --storagectl SATA --port 0 --device 0 --medium $vdi --type hdd 2>&1 | Out-Null
wsl -d Debian -u root -- bash -c "dd if=/mnt/c/Users/Administrator/Desktop/trae/Linuxqy/lfs-cache/diag-$Tag.raw of=/root/qianyu-lfs/diag-part.img bs=1M skip=1 count=16383 status=none; e2fsck -fy /root/qianyu-lfs/diag-part.img >/dev/null 2>&1; echo '== session.log =='; debugfs -R 'cat /var/log/qianyu/session.log' /root/qianyu-lfs/diag-part.img 2>/dev/null | tail -12; echo '== app.log =='; debugfs -R 'cat /var/log/qianyu/app.log' /root/qianyu-lfs/diag-part.img 2>/dev/null | tail -60"
Remove-Item $raw -Force -ErrorAction SilentlyContinue